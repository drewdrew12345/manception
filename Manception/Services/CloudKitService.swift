import Foundation
import CloudKit

actor CloudKitService {
    static let shared = CloudKitService()

    private let container = CKContainer(identifier: "iCloud.com.manception.app")
    private var privateDB: CKDatabase { container.privateCloudDatabase }
    private var sharedDB: CKDatabase { container.sharedCloudDatabase }

    // MARK: - Partner Pairing

    func sharePartnerCode(_ code: String, userName: String) async throws {
        let record = CKRecord(recordType: "PartnerInvite")
        record["code"] = code as CKRecordValue
        record["senderName"] = userName as CKRecordValue
        record["sentAt"] = Date() as CKRecordValue
        record["expiresAt"] = Calendar.current.date(byAdding: .day, value: 7, to: Date())! as CKRecordValue

        let publicDB = container.publicCloudDatabase
        try await publicDB.save(record)
    }

    func lookupPartnerCode(_ code: String) async throws -> (name: String, recordID: CKRecord.ID)? {
        let predicate = NSPredicate(format: "code == %@", code)
        let query = CKQuery(recordType: "PartnerInvite", predicate: predicate)

        let publicDB = container.publicCloudDatabase
        let (results, _) = try await publicDB.records(matching: query, resultsLimit: 1)

        for (_, result) in results {
            let record = try result.get()
            if let name = record["senderName"] as? String,
               let expiresAt = record["expiresAt"] as? Date,
               Date() < expiresAt {
                return (name: name, recordID: record.recordID)
            }
        }
        return nil
    }

    // MARK: - Sync Ideas

    func syncIdea(_ idea: DateIdea, toPartner partnerCode: String) async throws {
        let record = CKRecord(recordType: "SharedIdea")
        record["ideaId"] = idea.id.uuidString as CKRecordValue
        record["title"] = idea.title as CKRecordValue
        record["descriptionText"] = idea.descriptionText as CKRecordValue
        record["category"] = idea.category.rawValue as CKRecordValue
        record["tags"] = idea.tags as CKRecordValue
        record["estimatedCost"] = idea.estimatedCost.rawValue as CKRecordValue
        record["preferredTime"] = idea.preferredTime.rawValue as CKRecordValue
        record["locationName"] = (idea.locationName ?? "") as CKRecordValue
        record["partnerCode"] = partnerCode as CKRecordValue
        record["sharedAt"] = Date() as CKRecordValue

        let publicDB = container.publicCloudDatabase
        try await publicDB.save(record)
    }

    func fetchPartnerIdeas(partnerCode: String, since: Date? = nil) async throws -> [SharedIdeaData] {
        let basePredicate: NSPredicate
        if let since = since {
            basePredicate = NSPredicate(format: "partnerCode == %@ AND sharedAt > %@", partnerCode, since as NSDate)
        } else {
            basePredicate = NSPredicate(format: "partnerCode == %@", partnerCode)
        }

        let query = CKQuery(recordType: "SharedIdea", predicate: basePredicate)
        query.sortDescriptors = [NSSortDescriptor(key: "sharedAt", ascending: false)]

        let publicDB = container.publicCloudDatabase
        let (results, _) = try await publicDB.records(matching: query, resultsLimit: 50)

        var ideas: [SharedIdeaData] = []
        for (_, result) in results {
            if let record = try? result.get() {
                let idea = SharedIdeaData(
                    ideaId: UUID(uuidString: record["ideaId"] as? String ?? "") ?? UUID(),
                    title: record["title"] as? String ?? "",
                    descriptionText: record["descriptionText"] as? String ?? "",
                    category: InterestCategory(rawValue: record["category"] as? String ?? "") ?? .entertainment,
                    tags: record["tags"] as? [String] ?? [],
                    estimatedCost: CostRange(rawValue: record["estimatedCost"] as? String ?? "") ?? .moderate,
                    preferredTime: PreferredTime(rawValue: record["preferredTime"] as? String ?? "") ?? .evening,
                    locationName: record["locationName"] as? String,
                    sharedAt: record["sharedAt"] as? Date ?? Date()
                )
                ideas.append(idea)
            }
        }

        return ideas
    }

    // MARK: - Sync Plans

    func syncPlan(_ plan: PlanSuggestion, toPartner partnerCode: String) async throws {
        let record = CKRecord(recordType: "SharedPlan")
        record["planId"] = plan.id.uuidString as CKRecordValue
        record["title"] = plan.title as CKRecordValue
        record["descriptionText"] = plan.descriptionText as CKRecordValue
        record["status"] = plan.status.rawValue as CKRecordValue
        record["partnerCode"] = partnerCode as CKRecordValue
        record["sharedAt"] = Date() as CKRecordValue

        if let suggestedDate = plan.suggestedDate {
            record["suggestedDate"] = suggestedDate as CKRecordValue
        }

        let publicDB = container.publicCloudDatabase
        try await publicDB.save(record)
    }

    // MARK: - Subscribe to Changes

    func subscribeToPartnerUpdates(partnerCode: String) async throws {
        let predicate = NSPredicate(format: "partnerCode == %@", partnerCode)

        let subscription = CKQuerySubscription(
            recordType: "SharedIdea",
            predicate: predicate,
            options: [.firesOnRecordCreation]
        )

        let notificationInfo = CKSubscription.NotificationInfo()
        notificationInfo.titleLocalizationKey = "New Date Idea!"
        notificationInfo.alertLocalizationKey = "Your partner shared a new date idea. Tap to see it!"
        notificationInfo.shouldBadge = true
        notificationInfo.soundName = "default"

        subscription.notificationInfo = notificationInfo

        let publicDB = container.publicCloudDatabase
        try await publicDB.save(subscription)
    }
}

// MARK: - Data Transfer Objects

struct SharedIdeaData {
    let ideaId: UUID
    let title: String
    let descriptionText: String
    let category: InterestCategory
    let tags: [String]
    let estimatedCost: CostRange
    let preferredTime: PreferredTime
    let locationName: String?
    let sharedAt: Date

    func toDateIdea() -> DateIdea {
        DateIdea(
            title: title,
            descriptionText: descriptionText,
            category: category,
            source: .partner,
            tags: tags,
            estimatedCost: estimatedCost,
            preferredTime: preferredTime,
            locationName: locationName
        )
    }
}
