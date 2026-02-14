import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @State private var hasCompletedOnboarding = false

    var body: some View {
        Group {
            if let profile = profiles.first, profile.isOnboarded || hasCompletedOnboarding {
                ContentView(profile: profile)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            } else {
                OnboardingView(onComplete: {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        hasCompletedOnboarding = true
                    }
                })
                .transition(.opacity)
            }
        }
        .animation(.easeInOut, value: hasCompletedOnboarding)
        .onAppear {
            setupApp()
        }
    }

    private func setupApp() {
        // Configure AI service if key exists
        if let profile = profiles.first, let apiKey = profile.aiAPIKey {
            Task {
                await AIService.shared.configure(apiKey: apiKey)
            }
        }

        // Register notification categories
        NotificationService.shared.registerNotificationCategories()
    }
}

struct ContentView: View {
    let profile: UserProfile
    @State private var selectedTab: AppTab = .home
    @State private var showingNewIdea = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView(profile: profile)
                    .tag(AppTab.home)

                IdeasFeedView(profile: profile)
                    .tag(AppTab.ideas)

                Color.clear
                    .tag(AppTab.add)

                PlannerView(profile: profile)
                    .tag(AppTab.planner)

                ProfileView(profile: profile)
                    .tag(AppTab.profile)
            }
            .tint(.mcPrimary)

            // Custom Tab Bar
            CustomTabBar(selectedTab: $selectedTab, onAddTapped: {
                showingNewIdea = true
            })
        }
        .sheet(isPresented: $showingNewIdea) {
            NewIdeaView(profile: profile)
        }
        .background(Color.mcBackground)
    }
}

// MARK: - Custom Tab Bar

enum AppTab: Int, CaseIterable {
    case home = 0
    case ideas = 1
    case add = 2
    case planner = 3
    case profile = 4

    var title: String {
        switch self {
        case .home: return "Home"
        case .ideas: return "Ideas"
        case .add: return "Add"
        case .planner: return "Planner"
        case .profile: return "Profile"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .ideas: return "lightbulb.fill"
        case .add: return "plus"
        case .planner: return "sparkles"
        case .profile: return "person.fill"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selectedTab: AppTab
    var onAddTapped: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.rawValue) { tab in
                if tab == .add {
                    // Center add button
                    Button(action: onAddTapped) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient.mcPrimaryGradient)
                                .frame(width: 56, height: 56)
                                .shadow(color: .mcPrimary.opacity(0.5), radius: 8, y: 4)

                            Image(systemName: "plus")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .offset(y: -16)
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedTab = tab
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 20))
                                .symbolEffect(.bounce, value: selectedTab == tab)

                            Text(tab.title)
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundColor(selectedTab == tab ? .mcPrimary : .mcTextMuted)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 20)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    Rectangle()
                        .fill(Color.mcSurface.opacity(0.8))
                )
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Color.white.opacity(0.05))
                        .frame(height: 0.5)
                }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

#Preview {
    RootView()
        .modelContainer(for: [UserProfile.self, DateIdea.self, PlanSuggestion.self], inMemory: true)
}
