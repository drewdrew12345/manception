import SwiftUI
import SwiftData

struct PlanDetailView: View {
    let plan: PlanSuggestion
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var showDatePicker = false
    @State private var scheduledDate = Date()
    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerSection

                    // Reasoning (AI explanation)
                    if !plan.reasoning.isEmpty {
                        reasoningSection
                    }

                    // Steps
                    stepsSection

                    // Actions
                    actionsSection

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .background(Color.mcBackground)
            .navigationTitle("Plan Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        if plan.status != .completed {
                            Button("Mark Complete", systemImage: "checkmark.circle") {
                                plan.status = .completed
                                try? modelContext.save()
                            }
                        }
                        Button("Skip", systemImage: "forward") {
                            plan.status = .skipped
                            try? modelContext.save()
                            dismiss()
                        }
                        Divider()
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            showDeleteConfirm = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundColor(.mcTextSecondary)
                    }
                }
            }
            .sheet(isPresented: $showDatePicker) {
                datePickerSheet
            }
            .alert("Delete Plan?", isPresented: $showDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    if let eventId = plan.calendarEventId {
                        try? CalendarService.shared.deleteEvent(identifier: eventId)
                    }
                    modelContext.delete(plan)
                    try? modelContext.save()
                    dismiss()
                }
            } message: {
                Text("This will permanently remove this plan.")
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 16) {
            // Status badge
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: plan.status.icon)
                    Text(plan.status.rawValue)
                }
                .font(AppFont.label(13))
                .foregroundColor(statusColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(statusColor.opacity(0.15))
                .clipShape(Capsule())

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: plan.category.icon)
                    Text(plan.category.rawValue)
                }
                .font(AppFont.caption(12))
                .foregroundColor(.mcTextMuted)
            }

            Text(plan.title)
                .font(AppFont.title(26))
                .foregroundColor(.mcTextPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(plan.descriptionText)
                .font(AppFont.body(15))
                .foregroundColor(.mcTextSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Meta info
            HStack(spacing: 20) {
                MetaItem(icon: "clock", text: formatDuration(plan.estimatedDuration))
                MetaItem(icon: "dollarsign.circle", text: plan.estimatedCost.displayName)
                MetaItem(icon: "list.bullet", text: "\(plan.steps.count) steps")
            }

            if let date = plan.suggestedDate {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.mcInfo)
                    Text(date, style: .date)
                        .font(AppFont.label())
                        .foregroundColor(.mcInfo)
                    Text(date, style: .time)
                        .font(AppFont.caption())
                        .foregroundColor(.mcTextMuted)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.mcInfo.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    // MARK: - Reasoning

    private var reasoningSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "sparkle")
                    .foregroundColor(.mcSecondary)
                Text("Why This Plan Works")
                    .font(AppFont.label())
                    .foregroundColor(.mcTextPrimary)
            }

            Text(plan.reasoning)
                .font(AppFont.body(14))
                .foregroundColor(.mcTextSecondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.mcSecondary.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.mcSecondary.opacity(0.15), lineWidth: 1)
                )
        )
    }

    // MARK: - Steps

    private var stepsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("The Plan")
                .font(AppFont.heading(20))
                .foregroundColor(.mcTextPrimary)

            ForEach(Array(plan.steps.enumerated()), id: \.element.id) { index, step in
                StepRow(step: step, index: index, onToggle: {
                    plan.steps[index].isCompleted.toggle()
                    try? modelContext.save()
                })
            }
        }
    }

    // MARK: - Actions

    private var actionsSection: some View {
        VStack(spacing: 12) {
            switch plan.status {
            case .suggested:
                Button {
                    plan.status = .accepted
                    try? modelContext.save()
                } label: {
                    HStack {
                        Image(systemName: "checkmark.circle")
                        Text("Accept This Plan")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())

                Button {
                    showDatePicker = true
                } label: {
                    HStack {
                        Image(systemName: "calendar.badge.plus")
                        Text("Schedule It")
                    }
                }
                .buttonStyle(SecondaryButtonStyle())

            case .accepted:
                Button {
                    showDatePicker = true
                } label: {
                    HStack {
                        Image(systemName: "calendar.badge.plus")
                        Text("Add to Calendar")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())

            case .scheduled:
                Button {
                    plan.status = .completed
                    try? modelContext.save()
                } label: {
                    HStack {
                        Image(systemName: "star.fill")
                        Text("Mark as Complete")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())

            case .completed:
                HStack(spacing: 8) {
                    Image(systemName: "star.fill")
                        .foregroundColor(.mcAccent)
                    Text("Date Completed!")
                        .font(AppFont.heading())
                        .foregroundColor(.mcTextPrimary)
                }
                .frame(maxWidth: .infinity)
                .padding()

            case .skipped:
                EmptyView()
            }

            // Share with partner
            if let partnerCode = profile.linkedPartnerCode, plan.status != .skipped {
                Button {
                    Task {
                        try? await CloudKitService.shared.syncPlan(plan, toPartner: partnerCode)
                    }
                } label: {
                    HStack {
                        Image(systemName: "paperplane")
                        Text("Share with \(profile.partnerName)")
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    // MARK: - Date Picker Sheet

    private var datePickerSheet: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("When should this date happen?")
                    .font(AppFont.heading())
                    .foregroundColor(.mcTextPrimary)

                DatePicker(
                    "Date & Time",
                    selection: $scheduledDate,
                    in: Date()...,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.graphical)
                .tint(.mcPrimary)
                .colorScheme(.dark)

                Button("Schedule") {
                    Task {
                        let plannerVM = PlannerViewModel()
                        await plannerVM.schedulePlan(plan, date: scheduledDate, modelContext: modelContext)
                        showDatePicker = false
                    }
                }
                .buttonStyle(PrimaryButtonStyle())

                Spacer()
            }
            .padding(20)
            .background(Color.mcBackground)
            .navigationTitle("Schedule Date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { showDatePicker = false }
                        .foregroundColor(.mcTextSecondary)
                }
            }
        }
    }

    // MARK: - Helpers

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
        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours) hours"
        }
        return "\(minutes) min"
    }
}

// MARK: - Step Row

private struct StepRow: View {
    let step: PlanStep
    let index: Int
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Step number / completion
            VStack(spacing: 0) {
                Button(action: onToggle) {
                    ZStack {
                        Circle()
                            .fill(step.isCompleted ? Color.mcSuccess : Color.mcSurfaceLight)
                            .frame(width: 36, height: 36)

                        if step.isCompleted {
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        } else {
                            Text("\(index + 1)")
                                .font(AppFont.label(14))
                                .foregroundColor(.mcTextSecondary)
                        }
                    }
                }

                if index < 10 { // Just a visual connector
                    Rectangle()
                        .fill(Color.mcSurfaceLight)
                        .frame(width: 2, height: 40)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(step.title)
                    .font(AppFont.label())
                    .foregroundColor(step.isCompleted ? .mcTextMuted : .mcTextPrimary)
                    .strikethrough(step.isCompleted)

                Text(step.detail)
                    .font(AppFont.body(14))
                    .foregroundColor(.mcTextSecondary)

                HStack(spacing: 12) {
                    if let time = step.time {
                        Label(time, systemImage: "clock")
                            .font(AppFont.caption(11))
                            .foregroundColor(.mcAccent)
                    }
                    if let location = step.location {
                        Label(location, systemImage: "mappin")
                            .font(AppFont.caption(11))
                            .foregroundColor(.mcInfo)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Meta Item

private struct MetaItem: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12))
            Text(text)
                .font(AppFont.caption(12))
        }
        .foregroundColor(.mcTextMuted)
    }
}

#Preview {
    let plan = PlanSuggestion(
        title: "Sunset Dinner & Stargazing",
        descriptionText: "A romantic evening that combines great food with the magic of the night sky.",
        reasoning: "Both of you enjoy dining out and nature, so this plan brings those interests together.",
        steps: [
            PlanStep(order: 1, title: "Pick Up Flowers", detail: "Stop by the florist and pick up her favorite flowers.", time: "5:30 PM", location: "Local florist"),
            PlanStep(order: 2, title: "Dinner Reservation", detail: "Arrive at the restaurant. Share appetizers and try something new.", time: "6:30 PM", location: "The Italian Place"),
            PlanStep(order: 3, title: "Sunset Walk", detail: "Take a 20-minute walk to the lookout point.", time: "8:00 PM", location: "Hilltop Park"),
        ],
        estimatedDuration: 10800,
        estimatedCost: .moderate,
        category: .food
    )

    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserProfile.self, PlanSuggestion.self, DateIdea.self, configurations: config)
    let profile = UserProfile(name: "Alex", partnerName: "Jordan")
    container.mainContext.insert(profile)
    container.mainContext.insert(plan)

    return PlanDetailView(plan: plan, profile: profile)
        .modelContainer(container)
}
