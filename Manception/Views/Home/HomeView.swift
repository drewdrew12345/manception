import SwiftUI
import SwiftData

struct HomeView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DateIdea.createdAt, order: .reverse) private var recentIdeas: [DateIdea]
    @Query(sort: \PlanSuggestion.createdAt, order: .reverse) private var plans: [PlanSuggestion]
    @State private var plannerVM = PlannerViewModel()

    var activePlan: PlanSuggestion? {
        plans.first { $0.status == .scheduled || $0.status == .accepted }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Greeting header
                    greetingSection

                    // Active plan card
                    if let plan = activePlan {
                        activePlanSection(plan)
                    }

                    // Quick stats
                    statsSection

                    // Recent ideas
                    if !recentIdeas.isEmpty {
                        recentIdeasSection
                    }

                    // AI suggestion prompt
                    aiPromptSection

                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .background(Color.mcBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("Manception")
                        .font(AppFont.heading(24))
                        .foregroundColor(.mcTextPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Text(profile.avatarEmoji)
                        .font(.system(size: 28))
                }
            }
        }
    }

    // MARK: - Greeting

    private var greetingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(greetingText)
                .font(AppFont.title(28))
                .foregroundColor(.mcTextPrimary)

            if !profile.partnerName.isEmpty {
                Text("Plan something special for \(profile.partnerName)")
                    .font(AppFont.body())
                    .foregroundColor(.mcTextSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12: return "Good morning, \(profile.name)"
        case 12..<17: return "Good afternoon, \(profile.name)"
        default: return "Good evening, \(profile.name)"
        }
    }

    // MARK: - Active Plan

    private func activePlanSection(_ plan: PlanSuggestion) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: plan.status.icon)
                    .foregroundColor(.mcAccent)
                Text(plan.status == .scheduled ? "Upcoming Date" : "Plan Ready")
                    .font(AppFont.label())
                    .foregroundColor(.mcAccent)
                Spacer()
                if let date = plan.suggestedDate {
                    Text(date, style: .relative)
                        .font(AppFont.caption())
                        .foregroundColor(.mcTextMuted)
                }
            }

            Text(plan.title)
                .font(AppFont.heading())
                .foregroundColor(.mcTextPrimary)

            Text(plan.descriptionText)
                .font(AppFont.body(14))
                .foregroundColor(.mcTextSecondary)
                .lineLimit(2)

            // Step progress
            let completedSteps = plan.steps.filter(\.isCompleted).count
            HStack(spacing: 8) {
                ProgressView(value: Double(completedSteps), total: Double(plan.steps.count))
                    .tint(.mcPrimary)

                Text("\(completedSteps)/\(plan.steps.count) steps")
                    .font(AppFont.caption(11))
                    .foregroundColor(.mcTextMuted)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.mcCard)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient.mcPrimaryGradient.opacity(0.3),
                            lineWidth: 1
                        )
                )
        )
        .shadow(color: .mcPrimary.opacity(0.15), radius: 12, y: 6)
    }

    // MARK: - Stats

    private var statsSection: some View {
        HStack(spacing: 12) {
            StatCard(
                value: "\(recentIdeas.count)",
                label: "Ideas",
                icon: "lightbulb.fill",
                color: .mcAccent
            )

            StatCard(
                value: "\(plans.count)",
                label: "Plans",
                icon: "sparkles",
                color: .mcSecondary
            )

            StatCard(
                value: "\(plans.filter { $0.status == .completed }.count)",
                label: "Dates",
                icon: "heart.fill",
                color: .mcPrimary
            )
        }
    }

    // MARK: - Recent Ideas

    private var recentIdeasSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Ideas")
                    .font(AppFont.heading(18))
                    .foregroundColor(.mcTextPrimary)
                Spacer()
                Text("\(recentIdeas.count) total")
                    .font(AppFont.caption())
                    .foregroundColor(.mcTextMuted)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(recentIdeas.prefix(5))) { idea in
                        MiniIdeaCard(idea: idea)
                    }
                }
            }
        }
    }

    // MARK: - AI Prompt

    private var aiPromptSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "sparkle")
                    .font(.system(size: 24))
                    .foregroundColor(.mcSecondary)
                    .symbolEffect(.pulse)

                VStack(alignment: .leading, spacing: 4) {
                    Text("AI Date Planner")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextPrimary)

                    Text("Turn your ideas into actionable plans with AI")
                        .font(AppFont.caption())
                        .foregroundColor(.mcTextSecondary)
                }

                Spacer()
            }

            if recentIdeas.count >= 2 {
                Button {
                    Task {
                        let availableDates = (1...7).compactMap {
                            Calendar.current.date(byAdding: .day, value: $0, to: Date())
                        }
                        await plannerVM.generatePlan(
                            ideas: Array(recentIdeas.prefix(5)),
                            profile: profile,
                            availableDates: availableDates,
                            modelContext: modelContext
                        )
                    }
                } label: {
                    HStack {
                        if plannerVM.isGeneratingPlan {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(plannerVM.isGeneratingPlan ? "Crafting your plan..." : "Generate a Plan")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(plannerVM.isGeneratingPlan)
            } else {
                Text("Add at least 2 ideas to unlock AI planning")
                    .font(AppFont.caption())
                    .foregroundColor(.mcTextMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.mcSurfaceLight)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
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
}

// MARK: - Supporting Views

private struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)

            Text(value)
                .font(AppFont.heading(24))
                .foregroundColor(.mcTextPrimary)

            Text(label)
                .font(AppFont.caption(11))
                .foregroundColor(.mcTextMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .cardStyle()
    }
}

private struct MiniIdeaCard: View {
    let idea: DateIdea

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: idea.category.icon)
                    .font(.system(size: 14))
                    .foregroundColor(.mcPrimary)
                Spacer()
                Image(systemName: idea.source.icon)
                    .font(.system(size: 10))
                    .foregroundColor(.mcTextMuted)
            }

            Text(idea.title)
                .font(AppFont.label(13))
                .foregroundColor(.mcTextPrimary)
                .lineLimit(2)

            Text(idea.category.rawValue)
                .font(AppFont.caption(10))
                .foregroundColor(.mcTextMuted)
        }
        .frame(width: 140)
        .padding(12)
        .cardStyle()
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserProfile.self, DateIdea.self, PlanSuggestion.self, configurations: config)

    let profile = UserProfile(name: "Alex", partnerName: "Jordan", avatarEmoji: "💕")
    container.mainContext.insert(profile)

    return HomeView(profile: profile)
        .modelContainer(container)
}
