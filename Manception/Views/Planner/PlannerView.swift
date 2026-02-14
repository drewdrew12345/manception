import SwiftUI
import SwiftData

struct PlannerView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PlanSuggestion.createdAt, order: .reverse) private var plans: [PlanSuggestion]
    @Query(sort: \DateIdea.createdAt, order: .reverse) private var ideas: [DateIdea]
    @State private var viewModel = PlannerViewModel()
    @State private var selectedFilter: PlanFilter = .all
    @State private var showGenerateSheet = false
    @State private var selectedPlan: PlanSuggestion?

    enum PlanFilter: String, CaseIterable {
        case all = "All"
        case suggested = "Suggested"
        case scheduled = "Scheduled"
        case completed = "Completed"
    }

    var filteredPlans: [PlanSuggestion] {
        switch selectedFilter {
        case .all: return plans
        case .suggested: return plans.filter { $0.status == .suggested || $0.status == .accepted }
        case .scheduled: return plans.filter { $0.status == .scheduled }
        case .completed: return plans.filter { $0.status == .completed }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // AI Generate section
                    generateSection

                    // Filter chips
                    filterSection

                    // Plans list
                    if filteredPlans.isEmpty {
                        emptyState
                    } else {
                        plansListSection
                    }

                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .background(Color.mcBackground)
            .navigationTitle("AI Planner")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showGenerateSheet) {
                GeneratePlanSheet(
                    ideas: ideas,
                    profile: profile,
                    viewModel: viewModel,
                    modelContext: modelContext
                )
            }
            .sheet(item: $selectedPlan) { plan in
                PlanDetailView(plan: plan, profile: profile)
            }
        }
    }

    // MARK: - Generate Section

    private var generateSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(LinearGradient.mcCoolGradient)
                        .frame(width: 48, height: 48)

                    Image(systemName: "sparkles")
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                        .symbolEffect(.variableColor.iterative)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Generate a Date Plan")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextPrimary)
                    Text("AI creates a step-by-step plan from your ideas")
                        .font(AppFont.caption(12))
                        .foregroundColor(.mcTextSecondary)
                }

                Spacer()
            }

            Button {
                showGenerateSheet = true
            } label: {
                HStack {
                    Image(systemName: "wand.and.stars")
                    Text("Create New Plan")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(ideas.isEmpty)
            .opacity(ideas.isEmpty ? 0.5 : 1)

            if ideas.isEmpty {
                Text("Add some ideas first to generate plans")
                    .font(AppFont.caption())
                    .foregroundColor(.mcTextMuted)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.mcCard)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.mcSecondary.opacity(0.2), lineWidth: 1)
                )
        )
    }

    // MARK: - Filter

    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PlanFilter.allCases, id: \.rawValue) { filter in
                    FilterChip(
                        title: filter.rawValue,
                        isSelected: selectedFilter == filter,
                        onTap: { selectedFilter = filter }
                    )
                }
            }
        }
    }

    // MARK: - Plans List

    private var plansListSection: some View {
        LazyVStack(spacing: 12) {
            ForEach(filteredPlans) { plan in
                PlanCardView(plan: plan, onTap: {
                    selectedPlan = plan
                })
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundColor(.mcTextMuted)

            Text("No plans yet")
                .font(AppFont.heading())
                .foregroundColor(.mcTextPrimary)

            Text("Generate your first AI-powered\ndate plan above")
                .font(AppFont.body(14))
                .foregroundColor(.mcTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

// MARK: - Generate Plan Sheet

struct GeneratePlanSheet: View {
    let ideas: [DateIdea]
    let profile: UserProfile
    @Bindable var viewModel: PlannerViewModel
    let modelContext: ModelContext
    @Environment(\.dismiss) private var dismiss
    @State private var selectedIdeaIds: Set<UUID> = []
    @State private var selectedDate = Date()
    @State private var useSpecificDate = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Instructions
                    VStack(spacing: 8) {
                        Text("Select Ideas to Combine")
                            .font(AppFont.heading())
                            .foregroundColor(.mcTextPrimary)

                        Text("AI will weave these ideas into a cohesive date plan. Select up to 5 ideas or leave empty to use your most recent ones.")
                            .font(AppFont.body(14))
                            .foregroundColor(.mcTextSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 8)

                    // Ideas selector
                    LazyVStack(spacing: 8) {
                        ForEach(ideas) { idea in
                            IdeaSelectRow(
                                idea: idea,
                                isSelected: selectedIdeaIds.contains(idea.id),
                                onToggle: {
                                    if selectedIdeaIds.contains(idea.id) {
                                        selectedIdeaIds.remove(idea.id)
                                    } else if selectedIdeaIds.count < 5 {
                                        selectedIdeaIds.insert(idea.id)
                                    }
                                }
                            )
                        }
                    }

                    // Date preference
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: $useSpecificDate) {
                            Text("Target a specific date")
                                .font(AppFont.label())
                                .foregroundColor(.mcTextSecondary)
                        }
                        .tint(.mcPrimary)

                        if useSpecificDate {
                            DatePicker(
                                "Date",
                                selection: $selectedDate,
                                in: Date()...,
                                displayedComponents: [.date]
                            )
                            .datePickerStyle(.graphical)
                            .tint(.mcPrimary)
                            .colorScheme(.dark)
                        }
                    }
                    .padding(16)
                    .cardStyle()

                    // Generate button
                    Button {
                        viewModel.selectedIdeasForPlan = selectedIdeaIds
                        let dates = useSpecificDate ? [selectedDate] : (1...7).compactMap {
                            Calendar.current.date(byAdding: .day, value: $0, to: Date())
                        }
                        Task {
                            await viewModel.generatePlan(
                                ideas: ideas,
                                profile: profile,
                                availableDates: dates,
                                modelContext: modelContext
                            )
                            if viewModel.generatedPlan != nil {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack {
                            if viewModel.isGeneratingPlan {
                                ProgressView().tint(.white)
                            }
                            Text(viewModel.isGeneratingPlan ? "AI is thinking..." : "Generate Plan")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(viewModel.isGeneratingPlan)

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(AppFont.caption())
                            .foregroundColor(.mcError)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(20)
            }
            .background(Color.mcBackground)
            .navigationTitle("Generate Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.mcTextSecondary)
                }
            }
        }
    }
}

// MARK: - Idea Select Row

private struct IdeaSelectRow: View {
    let idea: DateIdea
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(isSelected ? .mcPrimary : .mcTextMuted)

                Image(systemName: idea.category.icon)
                    .font(.system(size: 16))
                    .foregroundColor(.mcPrimary)
                    .frame(width: 32, height: 32)
                    .background(Color.mcPrimary.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 2) {
                    Text(idea.title)
                        .font(AppFont.label(14))
                        .foregroundColor(.mcTextPrimary)
                    Text(idea.category.rawValue)
                        .font(AppFont.caption(11))
                        .foregroundColor(.mcTextMuted)
                }

                Spacer()

                Image(systemName: idea.source.icon)
                    .font(.system(size: 12))
                    .foregroundColor(.mcTextMuted)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.mcPrimary.opacity(0.08) : Color.mcCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.mcPrimary.opacity(0.3) : Color.white.opacity(0.04), lineWidth: 1)
                    )
            )
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}

// MARK: - Plan Card

struct PlanCardView: View {
    let plan: PlanSuggestion
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: plan.status.icon)
                            .font(.system(size: 12))
                        Text(plan.status.rawValue)
                            .font(AppFont.caption(11))
                    }
                    .foregroundColor(statusColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.15))
                    .clipShape(Capsule())

                    Spacer()

                    if let date = plan.suggestedDate {
                        Text(date, style: .date)
                            .font(AppFont.caption(11))
                            .foregroundColor(.mcTextMuted)
                    }
                }

                Text(plan.title)
                    .font(AppFont.heading(18))
                    .foregroundColor(.mcTextPrimary)
                    .multilineTextAlignment(.leading)

                Text(plan.descriptionText)
                    .font(AppFont.body(14))
                    .foregroundColor(.mcTextSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 16) {
                    Label("\(plan.steps.count) steps", systemImage: "list.bullet")
                    Label(plan.estimatedCost.rawValue, systemImage: "dollarsign.circle")
                    Label(formatDuration(plan.estimatedDuration), systemImage: "clock")
                }
                .font(AppFont.caption(11))
                .foregroundColor(.mcTextMuted)

                // Step progress
                let completedSteps = plan.steps.filter(\.isCompleted).count
                if completedSteps > 0 {
                    ProgressView(value: Double(completedSteps), total: Double(plan.steps.count))
                        .tint(.mcSuccess)
                }
            }
            .cardStyle()
        }
    }

    private var statusColor: Color {
        switch plan.status {
        case .suggested: return .mcAccent
        case .accepted: return .mcSuccess
        case .scheduled: return .mcInfo
        case .completed: return .mcSecondary
        case .skipped: return .mcTextMuted
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        if hours > 0 {
            return minutes > 0 ? "\(hours)h \(minutes)m" : "\(hours)h"
        }
        return "\(minutes)m"
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserProfile.self, DateIdea.self, PlanSuggestion.self, configurations: config)

    let profile = UserProfile(name: "Alex", partnerName: "Jordan")
    container.mainContext.insert(profile)

    return PlannerView(profile: profile)
        .modelContainer(container)
}
