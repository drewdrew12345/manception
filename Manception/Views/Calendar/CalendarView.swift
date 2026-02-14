import SwiftUI
import SwiftData

struct CalendarTabView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PlanSuggestion.suggestedDate) private var plans: [PlanSuggestion]
    @State private var viewModel = CalendarViewModel()
    @State private var selectedSlot: FreeSlot?

    var scheduledPlans: [PlanSuggestion] {
        plans.filter { $0.status == .scheduled && $0.suggestedDate != nil }
    }

    var plansForSelectedDate: [PlanSuggestion] {
        let calendar = Calendar.current
        return scheduledPlans.filter {
            guard let date = $0.suggestedDate else { return false }
            return calendar.isDate(date, inSameDayAs: viewModel.selectedDate)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Calendar access check
                    if !viewModel.hasCalendarAccess {
                        calendarAccessCard
                    }

                    // Week navigator
                    weekNavigator

                    // Day grid
                    weekGridView

                    // Events for selected day
                    selectedDaySection

                    // Free slots
                    if viewModel.hasCalendarAccess {
                        freeSlotsSection
                    }

                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .background(Color.mcBackground)
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await viewModel.checkAccess()
                if viewModel.hasCalendarAccess {
                    await viewModel.loadEvents()
                    await viewModel.loadFreeSlots()
                }
            }
        }
    }

    // MARK: - Calendar Access Card

    private var calendarAccessCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 32))
                .foregroundColor(.mcAccent)

            Text("Calendar access helps find free time")
                .font(AppFont.label())
                .foregroundColor(.mcTextPrimary)

            Text("We'll suggest dates when you're both free")
                .font(AppFont.caption())
                .foregroundColor(.mcTextSecondary)

            Button("Enable Calendar Access") {
                Task {
                    await viewModel.requestAccess()
                    if viewModel.hasCalendarAccess {
                        await viewModel.loadEvents()
                        await viewModel.loadFreeSlots()
                    }
                }
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(20)
        .cardStyle()
    }

    // MARK: - Week Navigator

    private var weekNavigator: some View {
        HStack {
            Button {
                viewModel.previousWeek()
            } label: {
                Image(systemName: "chevron.left")
                    .foregroundColor(.mcTextSecondary)
            }

            Spacer()

            Text(weekTitle)
                .font(AppFont.label())
                .foregroundColor(.mcTextPrimary)

            Spacer()

            Button {
                viewModel.nextWeek()
            } label: {
                Image(systemName: "chevron.right")
                    .foregroundColor(.mcTextSecondary)
            }
        }
    }

    private var weekTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: viewModel.selectedDate)
    }

    // MARK: - Week Grid

    private var weekGridView: some View {
        HStack(spacing: 6) {
            ForEach(viewModel.weekDates, id: \.self) { date in
                DayCell(
                    date: date,
                    isSelected: Calendar.current.isDate(date, inSameDayAs: viewModel.selectedDate),
                    isToday: Calendar.current.isDateInToday(date),
                    hasEvents: viewModel.hasEvents(on: date),
                    hasFreeSlot: viewModel.hasFreeSlot(on: date),
                    hasPlan: scheduledPlans.contains {
                        guard let planDate = $0.suggestedDate else { return false }
                        return Calendar.current.isDate(planDate, inSameDayAs: date)
                    },
                    onTap: { viewModel.selectDate(date) }
                )
            }
        }
    }

    // MARK: - Selected Day

    private var selectedDaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(selectedDayTitle)
                .font(AppFont.heading(18))
                .foregroundColor(.mcTextPrimary)

            // Scheduled plans for this day
            if !plansForSelectedDate.isEmpty {
                ForEach(plansForSelectedDate) { plan in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Color.mcPrimary)
                            .frame(width: 10, height: 10)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(plan.title)
                                .font(AppFont.label(14))
                                .foregroundColor(.mcTextPrimary)

                            if let date = plan.suggestedDate {
                                Text(date, style: .time)
                                    .font(AppFont.caption(12))
                                    .foregroundColor(.mcTextMuted)
                            }
                        }

                        Spacer()

                        Image(systemName: plan.category.icon)
                            .foregroundColor(.mcPrimary)
                    }
                    .padding(12)
                    .cardStyle()
                }
            }

            // Calendar events
            let dayEvents = viewModel.eventsForSelectedDate
            if !dayEvents.isEmpty {
                ForEach(dayEvents) { event in
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.mcInfo)
                            .frame(width: 4, height: 36)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.title)
                                .font(AppFont.label(14))
                                .foregroundColor(.mcTextPrimary)

                            HStack {
                                Text(event.startDate, style: .time)
                                Text("-")
                                Text(event.endDate, style: .time)
                            }
                            .font(AppFont.caption(11))
                            .foregroundColor(.mcTextMuted)
                        }

                        Spacer()

                        Text(event.calendarName)
                            .font(AppFont.caption(10))
                            .foregroundColor(.mcTextMuted)
                    }
                    .padding(10)
                    .background(Color.mcSurfaceLight)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }

            if plansForSelectedDate.isEmpty && dayEvents.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .font(.system(size: 24))
                            .foregroundColor(.mcTextMuted)
                        Text("Nothing planned")
                            .font(AppFont.caption())
                            .foregroundColor(.mcTextMuted)
                    }
                    Spacer()
                }
                .padding(.vertical, 20)
            }
        }
    }

    private var selectedDayTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: viewModel.selectedDate)
    }

    // MARK: - Free Slots

    private var freeSlotsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "sparkle")
                    .foregroundColor(.mcSuccess)
                Text("Available for Dates")
                    .font(AppFont.heading(18))
                    .foregroundColor(.mcTextPrimary)
            }

            if viewModel.isLoadingSlots {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if viewModel.freeSlots.isEmpty {
                Text("No free slots found in the next 2 weeks")
                    .font(AppFont.caption())
                    .foregroundColor(.mcTextMuted)
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                ForEach(Array(viewModel.freeSlots.prefix(5))) { slot in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(slot.formattedDate)
                                .font(AppFont.label(14))
                                .foregroundColor(.mcTextPrimary)
                            Text(slot.formattedTimeRange)
                                .font(AppFont.caption(12))
                                .foregroundColor(.mcTextMuted)
                        }

                        Spacer()

                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.mcSuccess)
                    }
                    .padding(12)
                    .background(Color.mcSuccess.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.mcSuccess.opacity(0.15), lineWidth: 1)
                    )
                }
            }
        }
    }
}

// MARK: - Day Cell

private struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let hasEvents: Bool
    let hasFreeSlot: Bool
    let hasPlan: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                Text(dayOfWeek)
                    .font(AppFont.caption(11))
                    .foregroundColor(isSelected ? .white : .mcTextMuted)

                Text(dayNumber)
                    .font(AppFont.label(16))
                    .foregroundColor(isSelected ? .white : (isToday ? .mcPrimary : .mcTextPrimary))

                // Indicator dots
                HStack(spacing: 3) {
                    if hasPlan {
                        Circle().fill(Color.mcPrimary).frame(width: 4, height: 4)
                    }
                    if hasEvents {
                        Circle().fill(Color.mcInfo).frame(width: 4, height: 4)
                    }
                    if hasFreeSlot {
                        Circle().fill(Color.mcSuccess).frame(width: 4, height: 4)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.mcPrimary : (isToday ? Color.mcPrimary.opacity(0.1) : Color.clear))
            )
        }
    }

    private var dayOfWeek: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date).uppercased()
    }

    private var dayNumber: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserProfile.self, PlanSuggestion.self, DateIdea.self, configurations: config)

    let profile = UserProfile(name: "Alex", partnerName: "Jordan")
    container.mainContext.insert(profile)

    return CalendarTabView(profile: profile)
        .modelContainer(container)
}
