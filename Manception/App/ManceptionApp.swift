import SwiftUI
import SwiftData

@main
struct ManceptionApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var notificationService = NotificationService.shared
    @State private var calendarService = CalendarService.shared

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            Interest.self,
            DateIdea.self,
            PlanSuggestion.self,
            PartnerSync.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .onReceive(NotificationCenter.default.publisher(for: .partnerDataUpdated)) { _ in
                    // Trigger partner data sync when CloudKit push arrives
                    Task { @MainActor in
                        let descriptor = FetchDescriptor<UserProfile>()
                        guard let context = try? sharedModelContainer.mainContext.fetch(descriptor).first else { return }
                        let vm = ProfileViewModel()
                        vm.profile = context
                        await vm.syncPartnerIdeas(modelContext: sharedModelContainer.mainContext)
                    }
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
