import SwiftUI
import SwiftData

struct ProfileView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = ProfileViewModel()
    @State private var showAPISettings = false
    @State private var showPartnerSettings = false
    @Query(sort: \PlanSuggestion.createdAt, order: .reverse) private var plans: [PlanSuggestion]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Profile header
                    profileHeader

                    // Stats grid
                    statsGrid

                    // Interests section
                    interestsSection

                    // Partner section
                    partnerSection

                    // Settings
                    settingsSection

                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .background(Color.mcBackground)
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                viewModel.loadProfile(from: modelContext)
            }
            .sheet(isPresented: $showAPISettings) {
                APISettingsSheet(profile: profile)
            }
            .sheet(isPresented: $showPartnerSettings) {
                PartnerSettingsSheet(profile: profile, viewModel: viewModel)
            }
        }
    }

    // MARK: - Profile Header

    private var profileHeader: some View {
        VStack(spacing: 12) {
            Text(profile.avatarEmoji)
                .font(.system(size: 64))
                .frame(width: 100, height: 100)
                .background(Color.mcSurfaceLight)
                .clipShape(Circle())
                .overlay(
                    Circle().stroke(
                        LinearGradient.mcPrimaryGradient,
                        lineWidth: 3
                    )
                )

            Text(profile.name)
                .font(AppFont.title(24))
                .foregroundColor(.mcTextPrimary)

            if !profile.partnerName.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.mcPrimary)
                    Text("with \(profile.partnerName)")
                        .font(AppFont.body(15))
                        .foregroundColor(.mcTextSecondary)
                }
            }
        }
    }

    // MARK: - Stats Grid

    private var statsGrid: some View {
        HStack(spacing: 12) {
            ProfileStatCard(
                value: "\(profile.ideas.count)",
                label: "Ideas Shared",
                icon: "lightbulb.fill",
                color: .mcAccent
            )

            ProfileStatCard(
                value: "\(plans.count)",
                label: "Plans Made",
                icon: "sparkles",
                color: .mcSecondary
            )

            ProfileStatCard(
                value: "\(plans.filter { $0.status == .completed }.count)",
                label: "Dates Done",
                icon: "star.fill",
                color: .mcPrimary
            )
        }
    }

    // MARK: - Interests

    private var interestsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Your Interests")
                    .font(AppFont.heading(18))
                    .foregroundColor(.mcTextPrimary)

                Spacer()

                Button {
                    Task {
                        await viewModel.analyzeInterestsFromIdeas(modelContext: modelContext)
                    }
                } label: {
                    HStack(spacing: 4) {
                        if viewModel.isAnalyzingInterests {
                            ProgressView().tint(.mcSecondary)
                        } else {
                            Image(systemName: "sparkle")
                        }
                        Text("Analyze")
                    }
                    .font(AppFont.caption(12))
                    .foregroundColor(.mcSecondary)
                }
                .disabled(viewModel.isAnalyzingInterests || profile.ideas.isEmpty)
            }

            if profile.interests.isEmpty {
                Text("No interests added yet")
                    .font(AppFont.caption())
                    .foregroundColor(.mcTextMuted)
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(profile.interests) { interest in
                        InterestTagView(interest: interest, onRemove: {
                            viewModel.removeInterest(interest, modelContext: modelContext)
                        })
                    }
                }
            }

            // AI suggested interests
            if viewModel.showSuggestedInterests && !viewModel.suggestedInterests.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkle")
                            .foregroundColor(.mcSecondary)
                        Text("Suggested by AI")
                            .font(AppFont.label(13))
                            .foregroundColor(.mcSecondary)
                    }

                    ForEach(viewModel.suggestedInterests, id: \.name) { suggestion in
                        HStack {
                            Image(systemName: suggestion.category.icon)
                                .font(.system(size: 14))
                                .foregroundColor(.mcSecondary)

                            Text(suggestion.name)
                                .font(AppFont.body(14))
                                .foregroundColor(.mcTextPrimary)

                            Spacer()

                            Button("Add") {
                                viewModel.applySuggestedInterest(suggestion, modelContext: modelContext)
                            }
                            .font(AppFont.caption(12))
                            .foregroundColor(.mcSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Color.mcSecondary.opacity(0.15))
                            .clipShape(Capsule())
                        }
                        .padding(10)
                        .background(Color.mcSecondary.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
        .padding(16)
        .cardStyle()
    }

    // MARK: - Partner Section

    private var partnerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Partner Connection")
                .font(AppFont.heading(18))
                .foregroundColor(.mcTextPrimary)

            HStack(spacing: 12) {
                Image(systemName: profile.linkedPartnerCode != nil ? "link.circle.fill" : "link.circle")
                    .font(.system(size: 24))
                    .foregroundColor(profile.linkedPartnerCode != nil ? .mcSuccess : .mcTextMuted)

                VStack(alignment: .leading, spacing: 2) {
                    Text(profile.linkedPartnerCode != nil ? "Connected" : "Not connected")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextPrimary)

                    Text("Code: \(profile.partnerCode)")
                        .font(AppFont.caption(12))
                        .foregroundColor(.mcTextMuted)
                }

                Spacer()

                Button("Manage") {
                    showPartnerSettings = true
                }
                .font(AppFont.label(13))
                .foregroundColor(.mcPrimary)
            }
        }
        .padding(16)
        .cardStyle()
    }

    // MARK: - Settings

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Settings")
                .font(AppFont.heading(18))
                .foregroundColor(.mcTextPrimary)

            SettingsRow(icon: "key.fill", color: .mcAccent, title: "AI API Key", subtitle: profile.aiAPIKey != nil ? "Configured" : "Not set") {
                showAPISettings = true
            }

            SettingsRow(icon: "bell.fill", color: .mcInfo, title: "Notifications", subtitle: "Manage alerts") {
                // Open app settings
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }

            SettingsRow(icon: "calendar", color: .mcSuccess, title: "Calendar", subtitle: "Manage access") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        }
        .padding(16)
        .cardStyle()
    }
}

// MARK: - Supporting Views

private struct ProfileStatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(color)

            Text(value)
                .font(AppFont.heading(22))
                .foregroundColor(.mcTextPrimary)

            Text(label)
                .font(AppFont.caption(10))
                .foregroundColor(.mcTextMuted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .cardStyle()
    }
}

struct InterestTagView: View {
    let interest: Interest
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: interest.category.icon)
                .font(.system(size: 11))

            Text(interest.name)
                .font(AppFont.caption(12))
                .lineLimit(1)

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
            }
        }
        .foregroundColor(.mcTextPrimary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule().fill(Color.mcSurfaceLight)
        )
        .overlay(
            Capsule().stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

private struct SettingsRow: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(color)
                    .frame(width: 32, height: 32)
                    .background(color.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(AppFont.label(14))
                        .foregroundColor(.mcTextPrimary)
                    Text(subtitle)
                        .font(AppFont.caption(11))
                        .foregroundColor(.mcTextMuted)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(.mcTextMuted)
            }
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrangement(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrangement(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrangement(proposal: ProposedViewSize, subviews: Subviews) -> (positions: [CGPoint], size: CGSize) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }

        return (positions, CGSize(width: maxX, height: y + rowHeight))
    }
}

// MARK: - API Settings Sheet

struct APISettingsSheet: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var apiKey: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.mcAccent)

                    Text("Claude API Key")
                        .font(AppFont.heading())
                        .foregroundColor(.mcTextPrimary)

                    Text("Enter your Anthropic API key to enable AI-powered date planning. Without a key, the app uses built-in suggestions.")
                        .font(AppFont.body(14))
                        .foregroundColor(.mcTextSecondary)
                        .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("API Key")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextSecondary)

                    SecureField("sk-ant-...", text: $apiKey)
                        .textFieldStyle(ManceptionTextFieldStyle())
                        .textContentType(.password)
                        .autocorrectionDisabled()
                }

                Button("Save") {
                    profile.aiAPIKey = apiKey
                    try? modelContext.save()
                    Task {
                        await AIService.shared.configure(apiKey: apiKey)
                    }
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(apiKey.isEmpty)
                .opacity(apiKey.isEmpty ? 0.5 : 1)

                Spacer()
            }
            .padding(20)
            .background(Color.mcBackground)
            .navigationTitle("API Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.mcTextSecondary)
                }
            }
            .onAppear {
                apiKey = profile.aiAPIKey ?? ""
            }
        }
    }
}

// MARK: - Partner Settings Sheet

struct PartnerSettingsSheet: View {
    let profile: UserProfile
    @Bindable var viewModel: ProfileViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var partnerCode = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Your code
                VStack(spacing: 12) {
                    Text("Your Partner Code")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextSecondary)

                    Text(profile.partnerCode)
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundColor(.mcPrimary)
                        .kerning(4)
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(Color.mcSurfaceLight)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Button {
                        UIPasteboard.general.string = profile.partnerCode
                    } label: {
                        HStack {
                            Image(systemName: "doc.on.doc")
                            Text("Copy Code")
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }

                Divider().background(Color.mcTextMuted.opacity(0.3))

                // Link partner
                if profile.linkedPartnerCode == nil {
                    VStack(spacing: 12) {
                        Text("Enter Partner's Code")
                            .font(AppFont.label())
                            .foregroundColor(.mcTextSecondary)

                        TextField("6-digit code", text: $partnerCode)
                            .textFieldStyle(ManceptionTextFieldStyle())
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()

                        Button("Link") {
                            profile.linkedPartnerCode = partnerCode.uppercased()
                            try? modelContext.save()
                            Task {
                                try? await CloudKitService.shared.subscribeToPartnerUpdates(partnerCode: partnerCode)
                            }
                            dismiss()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(partnerCode.count != 6)
                        .opacity(partnerCode.count == 6 ? 1 : 0.5)
                    }
                } else {
                    VStack(spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.mcSuccess)
                            Text("Connected")
                                .font(AppFont.label())
                                .foregroundColor(.mcSuccess)
                        }

                        Text("Partner code: \(profile.linkedPartnerCode ?? "")")
                            .font(AppFont.caption())
                            .foregroundColor(.mcTextMuted)

                        Button("Sync Now") {
                            Task {
                                await viewModel.syncPartnerIdeas(modelContext: modelContext)
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())

                        Button("Disconnect") {
                            viewModel.disconnectPartner(modelContext: modelContext)
                        }
                        .font(AppFont.label())
                        .foregroundColor(.mcError)
                    }
                }

                Spacer()
            }
            .padding(20)
            .background(Color.mcBackground)
            .navigationTitle("Partner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.mcPrimary)
                }
            }
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: UserProfile.self, DateIdea.self, PlanSuggestion.self, Interest.self, configurations: config)

    let profile = UserProfile(name: "Alex", partnerName: "Jordan", avatarEmoji: "💕")
    container.mainContext.insert(profile)

    return ProfileView(profile: profile)
        .modelContainer(container)
}
