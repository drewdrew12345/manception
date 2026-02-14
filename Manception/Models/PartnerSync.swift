import Foundation
import SwiftData

@Model
final class PartnerSync {
    @Attribute(.unique) var id: UUID
    var partnerCode: String
    var partnerName: String
    var isConnected: Bool
    var lastSyncDate: Date?
    var sharedIdeas: [SharedIdeaRecord]

    init(partnerCode: String, partnerName: String) {
        self.id = UUID()
        self.partnerCode = partnerCode
        self.partnerName = partnerName
        self.isConnected = false
        self.lastSyncDate = nil
        self.sharedIdeas = []
    }
}

struct SharedIdeaRecord: Codable, Identifiable, Hashable {
    var id: UUID
    var ideaId: UUID
    var title: String
    var category: InterestCategory
    var sharedAt: Date
    var direction: ShareDirection

    init(ideaId: UUID, title: String, category: InterestCategory, direction: ShareDirection) {
        self.id = UUID()
        self.ideaId = ideaId
        self.title = title
        self.category = category
        self.sharedAt = Date()
        self.direction = direction
    }
}

enum ShareDirection: String, Codable {
    case sent = "Sent"
    case received = "Received"
}

struct PartnerInvite: Codable {
    var code: String
    var senderName: String
    var sentAt: Date
    var expiresAt: Date

    var isExpired: Bool {
        Date() > expiresAt
    }

    init(code: String, senderName: String) {
        self.code = code
        self.senderName = senderName
        self.sentAt = Date()
        self.expiresAt = Calendar.current.date(byAdding: .day, value: 7, to: Date())!
    }
}
