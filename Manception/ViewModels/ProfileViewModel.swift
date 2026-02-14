import SwiftUI
import SwiftData

@Observable
final class ProfileViewModel {
    var profile: UserProfile?
    var interestBreakdown: [InterestCategory: Int] = [:]
    var ideaCount: Int = 0
    var planCount: Int = 0
    var completedDateCount: Int = 0
    var partnerSyncStatus: String = "Not connected"
    var isAnalyzingInterests: Bool = false
    var suggestedInterests: [SuggestedInterest] = []
    var showSuggestedInterests: Bool = false
    var apiKeyInput: String = ""
    var showAPIKeyField: Bool = false

    func loadProfile(from modelContext: ModelContext) {
        let descriptor = FetchDescriptor<UserProfile>()
        profile = (try? modelContext.fetch(descriptor))?.first

        if let profile = profile {
            // Calculate stats
            ideaCount = profile.ideas.count
            interestBreakdown = Dictionary(
                grouping: profile.interests,
                by: \.category
            ).mapValues(\.count)

            let planDescriptor = FetchDescriptor<PlanSuggestion>()
            let plans = (try? modelContext.fetch(planDescriptor)) ?? []
            planCount = plans.count
            completedDateCount = plans.filter { $0.status == .completed }.count

            if profile.linkedPartnerCode != nil {
                partnerSyncStatus = "Connected"
            }
        }
    }

    func updateProfile(modelContext: ModelContext) {
        guard let profile = profile else { return }
        try? modelContext.save()

        // If API key changed, configure AI service
        if !apiKeyInput.isEmpty {
            profile.aiAPIKey = apiKeyInput
            try? modelContext.save()
            Task {
                await AIService.shared.configure(apiKey: apiKeyInput)
            }
        }
    }

    func addInterest(_ category: InterestCategory, source: IdeaSource, modelContext: ModelContext) {
        guard let profile = profile else { return }

        let interest = Interest(name: category.rawValue, category: category, addedBy: source)
        profile.interests.append(interest)
        modelContext.insert(interest)
        try? modelContext.save()
        loadProfile(from: modelContext)
    }

    func removeInterest(_ interest: Interest, modelContext: ModelContext) {
        modelContext.delete(interest)
        try? modelContext.save()
        loadProfile(from: modelContext)
    }

    func analyzeInterestsFromIdeas(modelContext: ModelContext) async {
        guard let profile = profile else { return }
        isAnalyzingInterests = true

        do {
            let suggestions = try await AIService.shared.analyzeInterests(from: profile.ideas)
            suggestedInterests = suggestions
            showSuggestedInterests = true
        } catch {
            // Silently handle - non-critical feature
        }

        isAnalyzingInterests = false
    }

    func applySuggestedInterest(_ suggestion: SuggestedInterest, modelContext: ModelContext) {
        guard let profile = profile else { return }

        let existing = profile.interests.contains {
            $0.name == suggestion.name && $0.category == suggestion.category
        }

        guard !existing else { return }

        let interest = Interest(
            name: suggestion.name,
            category: suggestion.category,
            addedBy: .ai,
            strength: suggestion.strength
        )
        profile.interests.append(interest)
        modelContext.insert(interest)
        try? modelContext.save()
        loadProfile(from: modelContext)
    }

    func syncPartnerIdeas(modelContext: ModelContext) async {
        guard let profile = profile,
              let partnerCode = profile.linkedPartnerCode else { return }

        do {
            let partnerIdeas = try await CloudKitService.shared.fetchPartnerIdeas(partnerCode: partnerCode)

            for ideaData in partnerIdeas {
                let existingIds = profile.ideas.map(\.id)
                if !existingIds.contains(ideaData.ideaId) {
                    let idea = ideaData.toDateIdea()
                    profile.ideas.append(idea)
                    modelContext.insert(idea)
                }
            }

            try? modelContext.save()
            partnerSyncStatus = "Synced just now"
        } catch {
            partnerSyncStatus = "Sync failed"
        }
    }

    func disconnectPartner(modelContext: ModelContext) {
        guard let profile = profile else { return }
        profile.linkedPartnerCode = nil
        try? modelContext.save()
        partnerSyncStatus = "Not connected"
    }
}
