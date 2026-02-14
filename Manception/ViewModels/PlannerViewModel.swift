import SwiftUI
import SwiftData

@Observable
final class PlannerViewModel {
    var plans: [PlanSuggestion] = []
    var activePlan: PlanSuggestion?
    var isGeneratingPlan: Bool = false
    var selectedIdeasForPlan: Set<UUID> = []
    var generatedPlan: GeneratedPlan?
    var errorMessage: String?
    var showPlanResult: Bool = false

    func loadPlans(from modelContext: ModelContext) {
        let descriptor = FetchDescriptor<PlanSuggestion>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        plans = (try? modelContext.fetch(descriptor)) ?? []
        activePlan = plans.first { $0.status == .scheduled || $0.status == .accepted }
    }

    func generatePlan(
        ideas: [DateIdea],
        profile: UserProfile,
        availableDates: [Date],
        modelContext: ModelContext
    ) async {
        isGeneratingPlan = true
        errorMessage = nil

        let selectedIdeas = ideas.filter { selectedIdeasForPlan.contains($0.id) }
        let ideasToUse = selectedIdeas.isEmpty ? Array(ideas.prefix(5)) : selectedIdeas

        let userInterests = profile.interests.filter { $0.addedBy == .me }
        let partnerInterests = profile.interests.filter { $0.addedBy == .partner }

        do {
            let plan = try await AIService.shared.generateDatePlan(
                ideas: ideasToUse,
                userInterests: userInterests,
                partnerInterests: partnerInterests,
                availableDates: availableDates,
                userName: profile.name,
                partnerName: profile.partnerName
            )

            generatedPlan = plan
            showPlanResult = true

            // Save as a PlanSuggestion
            let category = ideasToUse.first?.category ?? .entertainment
            let planSuggestion = PlanSuggestion(
                title: plan.title,
                descriptionText: plan.description,
                reasoning: plan.reasoning,
                steps: plan.steps,
                suggestedDate: availableDates.first,
                estimatedDuration: plan.estimatedDuration,
                estimatedCost: plan.estimatedCost,
                category: category,
                sourceIdeas: ideasToUse
            )

            modelContext.insert(planSuggestion)
            try? modelContext.save()
            loadPlans(from: modelContext)

            // Notify
            await NotificationService.shared.schedulePlanSuggestionNotification(planTitle: plan.title)
        } catch {
            errorMessage = error.localizedDescription
        }

        isGeneratingPlan = false
    }

    func enhanceIdea(
        _ idea: DateIdea,
        partnerInterests: [Interest],
        availableDate: Date?,
        modelContext: ModelContext
    ) async {
        isGeneratingPlan = true
        errorMessage = nil

        do {
            let plan = try await AIService.shared.enhanceIdeaToPlan(
                idea: idea,
                partnerInterests: partnerInterests,
                availableDate: availableDate
            )

            generatedPlan = plan
            showPlanResult = true

            let planSuggestion = PlanSuggestion(
                title: plan.title,
                descriptionText: plan.description,
                reasoning: plan.reasoning,
                steps: plan.steps,
                suggestedDate: availableDate,
                estimatedDuration: plan.estimatedDuration,
                estimatedCost: plan.estimatedCost,
                category: idea.category,
                sourceIdeas: [idea]
            )

            modelContext.insert(planSuggestion)
            try? modelContext.save()
            loadPlans(from: modelContext)

            idea.isUsedInPlan = true
            try? modelContext.save()
        } catch {
            errorMessage = error.localizedDescription
        }

        isGeneratingPlan = false
    }

    func acceptPlan(_ plan: PlanSuggestion, modelContext: ModelContext) {
        plan.status = .accepted
        try? modelContext.save()
        loadPlans(from: modelContext)
    }

    func schedulePlan(_ plan: PlanSuggestion, date: Date, modelContext: ModelContext) async {
        plan.status = .scheduled
        plan.suggestedDate = date
        try? modelContext.save()

        // Create calendar event
        let endDate = date.addingTimeInterval(plan.estimatedDuration)
        let location = plan.steps.compactMap(\.location).first

        do {
            let eventId = try await CalendarService.shared.createDateEvent(
                title: "Date: \(plan.title)",
                startDate: date,
                endDate: endDate,
                location: location,
                notes: plan.descriptionText
            )
            plan.calendarEventId = eventId
            try? modelContext.save()

            // Schedule reminder notification
            await NotificationService.shared.scheduleDateReminder(planTitle: plan.title, date: date)
        } catch {
            errorMessage = "Could not add to calendar: \(error.localizedDescription)"
        }

        loadPlans(from: modelContext)
    }

    func completePlan(_ plan: PlanSuggestion, modelContext: ModelContext) {
        plan.status = .completed
        try? modelContext.save()
        loadPlans(from: modelContext)
    }

    func skipPlan(_ plan: PlanSuggestion, modelContext: ModelContext) {
        plan.status = .skipped
        try? modelContext.save()
        loadPlans(from: modelContext)
    }

    func deletePlan(_ plan: PlanSuggestion, modelContext: ModelContext) {
        if let eventId = plan.calendarEventId {
            try? CalendarService.shared.deleteEvent(identifier: eventId)
        }
        modelContext.delete(plan)
        try? modelContext.save()
        loadPlans(from: modelContext)
    }

    func toggleStepCompletion(_ planIndex: Int, stepIndex: Int, modelContext: ModelContext) {
        guard planIndex < plans.count else { return }
        let plan = plans[planIndex]
        guard stepIndex < plan.steps.count else { return }
        plan.steps[stepIndex].isCompleted.toggle()
        try? modelContext.save()
    }
}
