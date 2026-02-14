//
//  CloudKitBudgetService.swift
//  budget
//

import Foundation
import CloudKit

actor CloudKitBudgetService {
    private let container: CKContainer
    private let zoneName = "HouseholdBudget"
    private var cachedZoneID: CKRecordZone.ID?
    private let householdRecordType = "Household"
    private let transactionRecordType = "Transaction"
    private let categoryRecordType = "Category"

    init(containerIdentifier: String = "iCloud.topiaria.llc.budget") {
        container = CKContainer(identifier: containerIdentifier)
    }

    private var zoneID: CKRecordZone.ID {
        if let id = cachedZoneID { return id }
        return CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
    }

    private func setCachedZoneID(_ id: CKRecordZone.ID) {
        cachedZoneID = id
    }

    /// saves multiple records atomically (required for CKShare + rootRecord)
    private func saveRecords(_ records: [CKRecord], to database: CKDatabase) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let op = CKModifyRecordsOperation(recordsToSave: records, recordIDsToDelete: nil)
            op.savePolicy = .changedKeys
            op.modifyRecordsResultBlock = { result in
                switch result {
                case .success:
                    continuation.resume()
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
            database.add(op)
        }
    }

    // MARK: - Zone & Share Setup

    /// checks if iCloud account is available before CloudKit operations
    func ensureAccountAvailable() async throws {
        let status = try await container.accountStatus()
        switch status {
        case .available:
            return
        case .noAccount:
            throw CKError(.notAuthenticated, userInfo: [NSLocalizedDescriptionKey: "Sign in to iCloud in Settings to create a household."])
        case .restricted:
            throw CKError(.accountTemporarilyUnavailable, userInfo: [NSLocalizedDescriptionKey: "iCloud account is restricted."])
        case .couldNotDetermine:
            throw CKError(.serverRejectedRequest, userInfo: [NSLocalizedDescriptionKey: "Could not determine iCloud status. Sign in to iCloud and try again."])
        case .temporarilyUnavailable:
            throw CKError(.serviceUnavailable, userInfo: [NSLocalizedDescriptionKey: "iCloud is temporarily unavailable."])
        @unknown default:
            throw CKError(.internalError, userInfo: [NSLocalizedDescriptionKey: "Unknown iCloud status. Sign in to iCloud and try again."])
        }
    }

    /// creates zone and root record; returns share URL for inviting
    func createHouseholdAndShare() async throws -> URL {
        try await ensureAccountAvailable()
        let privateDB = container.privateCloudDatabase
        let ownerZoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
        setCachedZoneID(ownerZoneID)

        // create custom zone
        let zone = CKRecordZone(zoneID: ownerZoneID)
        _ = try await privateDB.save(zone)

        // create root "Household" record (required for share)
        let rootRecord = CKRecord(recordType: householdRecordType, recordID: CKRecord.ID(recordName: "household", zoneID: ownerZoneID))
        rootRecord["createdAt"] = Date()

        // create share - must be saved in same operation as rootRecord
        let share = CKShare(rootRecord: rootRecord, shareID: CKRecord.ID(recordName: "household-share", zoneID: ownerZoneID))
        share[CKShare.SystemFieldKey.title] = "Household Budget"
        share.publicPermission = .none

        // CloudKit requires root record and share to be saved together atomically
        try await saveRecords([rootRecord, share], to: privateDB)

        // seed default categories
        try await seedCategories(in: privateDB)

        guard let url = share.url else {
            throw CKError(.internalError, userInfo: [NSLocalizedDescriptionKey: "Share has no URL"])
        }
        return url
    }

    /// accepts a share from URL (for family member joining)
    func acceptShare(url: URL) async throws {
        try await ensureAccountAvailable()
        let metadata = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<CKShare.Metadata, Error>) in
            container.fetchShareMetadata(with: url) { metadata, error in
                if let error { continuation.resume(throwing: error); return }
                guard let metadata else {
                    continuation.resume(throwing: CKError(.internalError, userInfo: [NSLocalizedDescriptionKey: "No metadata"]))
                    return
                }
                continuation.resume(returning: metadata)
            }
        }
        _ = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<CKShare, Error>) in
            container.accept(metadata) { share, error in
                if let error { continuation.resume(throwing: error); return }
                guard let share else {
                    continuation.resume(throwing: CKError(.internalError, userInfo: [NSLocalizedDescriptionKey: "Accept failed"]))
                    return
                }
                continuation.resume(returning: share)
            }
        }
    }

    /// shared DB does not support zone-wide queries; use direct record fetch per zone (avoids recordName index)
    private func findSharedHouseholdZoneID() async -> CKRecordZone.ID? {
        let sharedDB = container.sharedCloudDatabase
        let zones: [CKRecordZone]
        do {
            zones = try await sharedDB.allRecordZones()
        } catch {
            return nil
        }
        for zone in zones {
            let id = CKRecord.ID(recordName: "household", zoneID: zone.zoneID)
            do {
                _ = try await sharedDB.record(for: id)
                return zone.zoneID
            } catch {
                continue
            }
        }
        return nil
    }

    /// check if we have access (either as owner or participant)
    func hasHouseholdAccess() async -> Bool {
        if let _ = await findSharedHouseholdZoneID() { return true }
        let privateDB = container.privateCloudDatabase
        do {
            _ = try await privateDB.record(for: CKRecord.ID(recordName: "household", zoneID: zoneID))
            return true
        } catch {
            return false
        }
    }

    /// returns which database to use (owner = private, participant = shared); caches zone ID
    func resolveDatabase() async throws -> CKDatabase {
        if let sharedZoneID = await findSharedHouseholdZoneID() {
            setCachedZoneID(sharedZoneID)
            return container.sharedCloudDatabase
        }
        setCachedZoneID(CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName))
        return container.privateCloudDatabase
    }

    // MARK: - Categories

    private let defaultCategories: [(String, String)] = [
        ("Groceries", "cart"),
        ("Dining", "fork.knife"),
        ("Transport", "car"),
        ("Shopping", "bag"),
        ("Entertainment", "film"),
        ("Bills", "doc.text"),
        ("Other", "ellipsis.circle")
    ]

    /// seeds default categories; skips on "already exists" (idempotent, no query)
    private func seedCategories(in database: CKDatabase) async throws {
        for (index, item) in defaultCategories.enumerated() {
            let id = CKRecord.ID(recordName: "category-\(item.0)", zoneID: zoneID)
            let record = CKRecord(recordType: categoryRecordType, recordID: id)
            record["name"] = item.0
            record["iconName"] = item.1
            record["sortOrder"] = index
            do {
                _ = try await database.save(record)
            } catch {
                if (error as? CKError)?.code == .serverRecordChanged { continue }
                if (error as NSError).localizedDescription.contains("already exists") { continue }
                throw error
            }
        }
    }

    /// fetches categories by known record IDs (avoids query / recordName index)
    func fetchCategories() async throws -> [BudgetCategory] {
        let db = try await resolveDatabase()
        let ids = defaultCategories.map { CKRecord.ID(recordName: "category-\($0.0)", zoneID: zoneID) }
        let results = try await db.records(for: ids)
        return results.compactMap { id, result in
            guard case .success(let record) = result else { return nil }
            return BudgetCategory(from: record)
        }.sorted { ($0.sortOrder, $0.name) < ($1.sortOrder, $1.name) }
    }

    // MARK: - Transactions

    private static let transactionDesiredKeys: [CKRecord.FieldKey] = ["amount", "categoryName", "vendor", "notes", "date"]

    /// fetches transactions via recordZoneChanges (avoids query / recordName index)
    func fetchTransactions() async throws -> [BudgetTransaction] {
        let db = try await resolveDatabase()
        var transactions: [BudgetTransaction] = []
        var token: CKServerChangeToken? = nil
        repeat {
            let (modResults, _, newToken, moreComing) = try await db.recordZoneChanges(
                inZoneWith: zoneID, since: token,
                desiredKeys: Self.transactionDesiredKeys,
                resultsLimit: 100
            )
            for (_, result) in modResults {
                if case .success(let mod) = result, mod.record.recordType == transactionRecordType {
                    transactions.append(BudgetTransaction(from: mod.record))
                }
            }
            token = newToken
            if !moreComing { break }
        } while true
        return transactions.sorted { $0.date > $1.date }
    }

    func saveTransaction(_ tx: BudgetTransaction) async throws {
        let db = try await resolveDatabase()
        let id = CKRecord.ID(recordName: tx.id, zoneID: zoneID)
        let record = tx.toRecord(recordID: id)
        // .changedKeys required for updates: we create fresh record (no etag), default .ifServerRecordUnchanged would fail
        _ = try await db.modifyRecords(saving: [record], deleting: [], savePolicy: .changedKeys)
    }

    func saveNewTransaction(_ tx: BudgetTransaction) async throws {
        var txWithID = tx
        txWithID.id = UUID().uuidString
        try await saveTransaction(txWithID)
    }

    func updateTransaction(_ tx: BudgetTransaction) async throws {
        try await saveTransaction(tx)
    }

    func deleteTransaction(id: String) async throws {
        let db = try await resolveDatabase()
        let recordID = CKRecord.ID(recordName: id, zoneID: zoneID)
        try await db.deleteRecord(withID: recordID)
    }
}

// MARK: - CKRecord Mapping (nonisolated for use from CloudKitBudgetService actor)

extension BudgetTransaction {
    nonisolated init(from record: CKRecord) {
        id = record.recordID.recordName
        amount = record["amount"] as? Double ?? 0
        categoryName = record["categoryName"] as? String ?? ""
        vendor = record["vendor"] as? String ?? ""
        notes = record["notes"] as? String ?? ""
        date = record["date"] as? Date ?? Date()
    }

    nonisolated func toRecord(recordID: CKRecord.ID) -> CKRecord {
        let record = CKRecord(recordType: "Transaction", recordID: recordID)
        record["amount"] = amount
        record["categoryName"] = categoryName
        record["vendor"] = vendor
        record["notes"] = notes
        record["date"] = date
        return record
    }
}

extension BudgetCategory {
    nonisolated init?(from record: CKRecord) {
        guard let name = record["name"] as? String else { return nil }
        id = record.recordID.recordName
        self.name = name
        iconName = record["iconName"] as? String ?? "folder"
        sortOrder = record["sortOrder"] as? Int ?? 0
    }
}
