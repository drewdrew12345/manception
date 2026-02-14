import Foundation
import SwiftData

@Model
final class UserProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var partnerName: String
    var partnerCode: String
    var linkedPartnerCode: String?
    var createdAt: Date
    var avatarEmoji: String

    @Relationship(deleteRule: .cascade) var interests: [Interest]
    @Relationship(deleteRule: .cascade) var ideas: [DateIdea]

    var isOnboarded: Bool
    var aiAPIKey: String?
    var notificationsEnabled: Bool
    var calendarAccessGranted: Bool

    init(
        name: String = "",
        partnerName: String = "",
        avatarEmoji: String = "💕"
    ) {
        self.id = UUID()
        self.name = name
        self.partnerName = partnerName
        self.partnerCode = Self.generatePartnerCode()
        self.linkedPartnerCode = nil
        self.createdAt = Date()
        self.avatarEmoji = avatarEmoji
        self.interests = []
        self.ideas = []
        self.isOnboarded = false
        self.aiAPIKey = nil
        self.notificationsEnabled = false
        self.calendarAccessGranted = false
    }

    static func generatePartnerCode() -> String {
        let characters = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in characters.randomElement()! })
    }
}

@Model
final class Interest {
    @Attribute(.unique) var id: UUID
    var name: String
    var category: InterestCategory
    var strength: Double
    var addedBy: IdeaSource
    var createdAt: Date

    var userProfile: UserProfile?

    init(name: String, category: InterestCategory, addedBy: IdeaSource, strength: Double = 1.0) {
        self.id = UUID()
        self.name = name
        self.category = category
        self.strength = strength
        self.addedBy = addedBy
        self.createdAt = Date()
    }
}

enum InterestCategory: String, Codable, CaseIterable, Identifiable {
    case food = "Food & Dining"
    case outdoors = "Outdoors & Nature"
    case arts = "Arts & Culture"
    case entertainment = "Entertainment"
    case wellness = "Wellness & Relaxation"
    case adventure = "Adventure & Travel"
    case learning = "Learning & Classes"
    case nightlife = "Nightlife & Social"
    case homeDate = "Cozy Night In"
    case sports = "Sports & Active"
    case shopping = "Shopping & Markets"
    case seasonal = "Seasonal & Holidays"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .food: return "fork.knife"
        case .outdoors: return "leaf.fill"
        case .arts: return "paintpalette.fill"
        case .entertainment: return "film.fill"
        case .wellness: return "sparkles"
        case .adventure: return "airplane"
        case .learning: return "book.fill"
        case .nightlife: return "moon.stars.fill"
        case .homeDate: return "house.fill"
        case .sports: return "figure.run"
        case .shopping: return "bag.fill"
        case .seasonal: return "snowflake"
        }
    }

    var gradient: [String] {
        switch self {
        case .food: return ["#FF6B6B", "#FF8E53"]
        case .outdoors: return ["#56AB2F", "#A8E063"]
        case .arts: return ["#667EEA", "#764BA2"]
        case .entertainment: return ["#F093FB", "#F5576C"]
        case .wellness: return ["#4FACFE", "#00F2FE"]
        case .adventure: return ["#43E97B", "#38F9D7"]
        case .learning: return ["#FA709A", "#FEE140"]
        case .nightlife: return ["#A18CD1", "#FBC2EB"]
        case .homeDate: return ["#FCCB90", "#D57EEB"]
        case .sports: return ["#08AEEA", "#2AF598"]
        case .shopping: return ["#FF9A9E", "#FECFEF"]
        case .seasonal: return ["#89F7FE", "#66A6FF"]
        }
    }
}
