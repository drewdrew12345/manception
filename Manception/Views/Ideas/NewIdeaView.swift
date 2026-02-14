import SwiftUI
import SwiftData

struct NewIdeaView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var description = ""
    @State private var category: InterestCategory = .food
    @State private var cost: CostRange = .moderate
    @State private var time: PreferredTime = .evening
    @State private var isIndoor = true
    @State private var location = ""
    @State private var tags = ""
    @State private var notes = ""
    @State private var source: IdeaSource = .me
    @State private var showingCategoryPicker = false

    var isValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        !description.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Source selector
                    sourceSelector

                    // Title & Description
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Title")
                                .font(AppFont.label())
                                .foregroundColor(.mcTextSecondary)
                            TextField("e.g., Sunset Picnic at the Park", text: $title)
                                .textFieldStyle(ManceptionTextFieldStyle())
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(AppFont.label())
                                .foregroundColor(.mcTextSecondary)
                            TextField("Describe the idea...", text: $description, axis: .vertical)
                                .lineLimit(3...6)
                                .textFieldStyle(ManceptionTextFieldStyle())
                        }
                    }

                    // Category
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Category")
                            .font(AppFont.label())
                            .foregroundColor(.mcTextSecondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(InterestCategory.allCases) { cat in
                                    FilterChip(
                                        title: cat.rawValue,
                                        icon: cat.icon,
                                        isSelected: category == cat,
                                        onTap: { category = cat }
                                    )
                                }
                            }
                        }
                    }

                    // Cost & Time
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Budget")
                                .font(AppFont.label())
                                .foregroundColor(.mcTextSecondary)

                            Picker("Cost", selection: $cost) {
                                ForEach(CostRange.allCases) { range in
                                    Text(range.rawValue).tag(range)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Indoor?")
                                .font(AppFont.label())
                                .foregroundColor(.mcTextSecondary)

                            Toggle("", isOn: $isIndoor)
                                .tint(.mcPrimary)
                                .labelsHidden()
                        }
                        .frame(width: 70)
                    }

                    // Preferred Time
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Best Time")
                            .font(AppFont.label())
                            .foregroundColor(.mcTextSecondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(PreferredTime.allCases) { pt in
                                    Button {
                                        time = pt
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: pt.icon)
                                                .font(.system(size: 12))
                                            Text(pt.rawValue)
                                                .font(AppFont.caption(12))
                                        }
                                        .foregroundColor(time == pt ? .white : .mcTextSecondary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(
                                            Capsule().fill(
                                                time == pt ? Color.mcPrimary : Color.mcSurfaceLight
                                            )
                                        )
                                    }
                                }
                            }
                        }
                    }

                    // Location
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Location (optional)")
                            .font(AppFont.label())
                            .foregroundColor(.mcTextSecondary)
                        TextField("Restaurant name, park, etc.", text: $location)
                            .textFieldStyle(ManceptionTextFieldStyle())
                    }

                    // Tags
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Tags (comma-separated)")
                            .font(AppFont.label())
                            .foregroundColor(.mcTextSecondary)
                        TextField("romantic, outdoors, foodie...", text: $tags)
                            .textFieldStyle(ManceptionTextFieldStyle())
                    }

                    // Notes
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes (optional)")
                            .font(AppFont.label())
                            .foregroundColor(.mcTextSecondary)
                        TextField("Any extra details or tips...", text: $notes, axis: .vertical)
                            .lineLimit(2...4)
                            .textFieldStyle(ManceptionTextFieldStyle())
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .background(Color.mcBackground)
            .navigationTitle("New Idea")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.mcTextSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        saveIdea()
                    }
                    .foregroundColor(.mcPrimary)
                    .fontWeight(.semibold)
                    .disabled(!isValid)
                    .opacity(isValid ? 1 : 0.4)
                }
            }
        }
    }

    // MARK: - Source Selector

    private var sourceSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("This idea is...")
                .font(AppFont.label())
                .foregroundColor(.mcTextSecondary)

            HStack(spacing: 10) {
                SourceButton(
                    source: .me,
                    label: "My Idea",
                    isSelected: source == .me,
                    onTap: { source = .me }
                )

                SourceButton(
                    source: .partner,
                    label: "For \(profile.partnerName.isEmpty ? "Partner" : profile.partnerName)",
                    isSelected: source == .partner,
                    onTap: { source = .partner }
                )
            }
        }
    }

    // MARK: - Save

    private func saveIdea() {
        let tagList = tags
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let idea = DateIdea(
            title: title.trimmingCharacters(in: .whitespaces),
            descriptionText: description.trimmingCharacters(in: .whitespaces),
            category: category,
            source: source,
            tags: tagList,
            estimatedCost: cost,
            isIndoor: isIndoor,
            preferredTime: time,
            locationName: location.isEmpty ? nil : location,
            notes: notes.isEmpty ? nil : notes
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

        // Trigger notification for partner
        if source == .me {
            NotificationService.shared.scheduleNewIdeaNotification(
                ideaTitle: idea.title,
                fromPartner: profile.name
            )
        }

        dismiss()
    }
}

// MARK: - Source Button

private struct SourceButton: View {
    let source: IdeaSource
    let label: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: source.icon)
                    .font(.system(size: 16))
                Text(label)
                    .font(AppFont.label(14))
            }
            .foregroundColor(isSelected ? .white : .mcTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.mcPrimary.opacity(0.6) : Color.mcSurfaceLight)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.mcPrimary : Color.white.opacity(0.06), lineWidth: 1)
                    )
            )
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserProfile.self, DateIdea.self, configurations: config)

    let profile = UserProfile(name: "Alex", partnerName: "Jordan")
    container.mainContext.insert(profile)

    return NewIdeaView(profile: profile)
        .modelContainer(container)
}
