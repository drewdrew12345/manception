import Foundation
import SwiftData

@Model
final class PlanSuggestion {
    @Attribute(.unique) var id: UUID
    var title: String
    var descriptionText: String
    var reasoning: String
    var steps: [PlanStep]
    var suggestedDate: Date?
    var estimatedDuration: TimeInterval
    var estimatedCost: CostRange
    var category: InterestCategory
    var status: PlanStatus
    var calendarEventId: String?
    var createdAt: Date

    var sourceIdeas: [DateIdea]

    init(
        title: String,
        descriptionText: String,
        reasoning: String,
        steps: [PlanStep],
        suggestedDate: Date? = nil,
        estimatedDuration: TimeInterval = 7200,
        estimatedCost: CostRange = .moderate,
        category: InterestCategory = .food,
        sourceIdeas: [DateIdea] = []
    ) {
        self.id = UUID()
        self.title = title
        self.descriptionText = descriptionText
        self.reasoning = reasoning
        self.steps = steps
        self.suggestedDate = suggestedDate
        self.estimatedDuration = estimatedDuration
        self.estimatedCost = estimatedCost
        self.category = category
        self.status = .suggested
        self.calendarEventId = nil
        self.sourceIdeas = sourceIdeas
        self.createdAt = Date()
    }
}

struct PlanStep: Codable, Identifiable, Hashable {
    var id: UUID
    var order: Int
    var title: String
    var detail: String
    var time: String?
    var location: String?
    var isCompleted: Bool

    init(order: Int, title: String, detail: String, time: String? = nil, location: String? = nil) {
        self.id = UUID()
        self.order = order
        self.title = title
        self.detail = detail
        self.time = time
        self.location = location
        self.isCompleted = false
    }
}

enum PlanStatus: String, Codable, CaseIterable {
    case suggested = "Suggested"
    case accepted = "Accepted"
    case scheduled = "Scheduled"
    case completed = "Completed"
    case skipped = "Skipped"

    var icon: String {
        switch self {
        case .suggested: return "lightbulb.fill"
        case .accepted: return "checkmark.circle.fill"
        case .scheduled: return "calendar.badge.clock"
        case .completed: return "star.fill"
        case .skipped: return "forward.fill"
        }
    }

    var color: String {
        switch self {
        case .suggested: return "amber"
        case .accepted: return "green"
        case .scheduled: return "blue"
        case .completed: return "purple"
        case .skipped: return "gray"
        }
    }
}
