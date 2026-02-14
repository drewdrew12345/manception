import Foundation
import SwiftData

@Model
final class DateIdea {
    @Attribute(.unique) var id: UUID
    var title: String
    var descriptionText: String
    var category: InterestCategory
    var source: IdeaSource
    var tags: [String]
    var estimatedCost: CostRange
    var isIndoor: Bool
    var preferredTime: PreferredTime
    var locationName: String?
    var locationAddress: String?
    var notes: String?
    var isFavorited: Bool
    var isUsedInPlan: Bool
    var createdAt: Date

    var userProfile: UserProfile?
    @Relationship(inverse: \PlanSuggestion.sourceIdeas) var plans: [PlanSuggestion]?

    init(
        title: String,
        descriptionText: String,
        category: InterestCategory,
        source: IdeaSource,
        tags: [String] = [],
        estimatedCost: CostRange = .moderate,
        isIndoor: Bool = true,
        preferredTime: PreferredTime = .evening,
        locationName: String? = nil,
        locationAddress: String? = nil,
        notes: String? = nil
    ) {
        self.id = UUID()
        self.title = title
        self.descriptionText = descriptionText
        self.category = category
        self.source = source
        self.tags = tags
        self.estimatedCost = estimatedCost
        self.isIndoor = isIndoor
        self.preferredTime = preferredTime
        self.locationName = locationName
        self.locationAddress = locationAddress
        self.notes = notes
        self.isFavorited = false
        self.isUsedInPlan = false
        self.createdAt = Date()
    }
}

enum IdeaSource: String, Codable, CaseIterable {
    case me = "From Me"
    case partner = "From Partner"
    case ai = "AI Suggested"

    var icon: String {
        switch self {
        case .me: return "person.fill"
        case .partner: return "heart.fill"
        case .ai: return "sparkle"
        }
    }
}

enum CostRange: String, Codable, CaseIterable, Identifiable {
    case free = "Free"
    case budget = "$"
    case moderate = "$$"
    case splurge = "$$$"
    case luxury = "$$$$"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .free: return "Free"
        case .budget: return "Budget-Friendly"
        case .moderate: return "Moderate"
        case .splurge: return "Splurge"
        case .luxury: return "Luxury"
        }
    }
}

enum PreferredTime: String, Codable, CaseIterable, Identifiable {
    case morning = "Morning"
    case afternoon = "Afternoon"
    case evening = "Evening"
    case lateNight = "Late Night"
    case weekend = "Weekend"
    case anyTime = "Any Time"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .morning: return "sunrise.fill"
        case .afternoon: return "sun.max.fill"
        case .evening: return "sunset.fill"
        case .lateNight: return "moon.fill"
        case .weekend: return "calendar"
        case .anyTime: return "clock.fill"
        }
    }
}
