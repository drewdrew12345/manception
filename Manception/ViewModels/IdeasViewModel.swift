import SwiftUI
import SwiftData

@Observable
final class IdeasViewModel {
    var ideas: [DateIdea] = []
    var filteredIdeas: [DateIdea] = []
    var selectedCategory: InterestCategory?
    var selectedSource: IdeaSource?
    var searchText: String = ""
    var isShowingNewIdea: Bool = false
    var isLoadingAISuggestions: Bool = false
    var aiSuggestions: [IdeaSuggestion] = []
    var showAISuggestions: Bool = false
    var errorMessage: String?

    // New idea form
    var newIdeaTitle: String = ""
    var newIdeaDescription: String = ""
    var newIdeaCategory: InterestCategory = .food
    var newIdeaCost: CostRange = .moderate
    var newIdeaTime: PreferredTime = .evening
    var newIdeaIsIndoor: Bool = true
    var newIdeaLocation: String = ""
    var newIdeaTags: String = ""
    var newIdeaNotes: String = ""
    var newIdeaSource: IdeaSource = .me

    func loadIdeas(from modelContext: ModelContext) {
        let descriptor = FetchDescriptor<DateIdea>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        ideas = (try? modelContext.fetch(descriptor)) ?? []
        applyFilters()
    }

    func applyFilters() {
        var result = ideas

        if let category = selectedCategory {
            result = result.filter { $0.category == category }
        }

        if let source = selectedSource {
            result = result.filter { $0.source == source }
        }

        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.descriptionText.localizedCaseInsensitiveContains(searchText) ||
                $0.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }

        filteredIdeas = result
    }

    func saveNewIdea(modelContext: ModelContext, profile: UserProfile) {
        let tags = newIdeaTags
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let idea = DateIdea(
            title: newIdeaTitle.trimmingCharacters(in: .whitespaces),
            descriptionText: newIdeaDescription.trimmingCharacters(in: .whitespaces),
            category: newIdeaCategory,
            source: newIdeaSource,
            tags: tags,
            estimatedCost: newIdeaCost,
            isIndoor: newIdeaIsIndoor,
            preferredTime: newIdeaTime,
            locationName: newIdeaLocation.isEmpty ? nil : newIdeaLocation,
            notes: newIdeaNotes.isEmpty ? nil : newIdeaNotes
        )

        profile.ideas.append(idea)
        modelContext.insert(idea)
        try? modelContext.save()

        // Sync to partner if connected
        if let partnerCode = profile.linkedPartnerCode {
            Task {
                try? await CloudKitService.shared.syncIdea(idea, toPartner: partnerCode)
            }
        }

        // Notify partner
        if newIdeaSource == .me {
            NotificationService.shared.scheduleInspirationNotification()
        }

        resetNewIdeaForm()
        loadIdeas(from: modelContext)
    }

    func deleteIdea(_ idea: DateIdea, modelContext: ModelContext) {
        modelContext.delete(idea)
        try? modelContext.save()
        loadIdeas(from: modelContext)
    }

    func toggleFavorite(_ idea: DateIdea, modelContext: ModelContext) {
        idea.isFavorited.toggle()
        try? modelContext.save()
    }

    func fetchAISuggestions(profile: UserProfile) async {
        isLoadingAISuggestions = true
        errorMessage = nil

        let userInterests = profile.interests.filter { $0.addedBy == .me }
        let partnerInterests = profile.interests.filter { $0.addedBy == .partner }

        do {
            let suggestions = try await AIService.shared.suggestIdeas(
                userInterests: userInterests,
                partnerInterests: partnerInterests,
                existingIdeas: ideas,
                userName: profile.name,
                partnerName: profile.partnerName
            )
            aiSuggestions = suggestions
            showAISuggestions = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoadingAISuggestions = false
    }

    func addAISuggestionAsIdea(_ suggestion: IdeaSuggestion, modelContext: ModelContext, profile: UserProfile) {
        let idea = DateIdea(
            title: suggestion.title,
            descriptionText: suggestion.description,
            category: suggestion.category,
            source: .ai,
            tags: suggestion.tags,
            estimatedCost: suggestion.estimatedCost,
            preferredTime: suggestion.preferredTime
        )

        profile.ideas.append(idea)
        modelContext.insert(idea)
        try? modelContext.save()
        loadIdeas(from: modelContext)
    }

    private func resetNewIdeaForm() {
        newIdeaTitle = ""
        newIdeaDescription = ""
        newIdeaCategory = .food
        newIdeaCost = .moderate
        newIdeaTime = .evening
        newIdeaIsIndoor = true
        newIdeaLocation = ""
        newIdeaTags = ""
        newIdeaNotes = ""
        newIdeaSource = .me
        isShowingNewIdea = false
    }
}
