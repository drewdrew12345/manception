import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = OnboardingViewModel()
    var onComplete: () -> Void

    var body: some View {
        ZStack {
            // Animated background
            Color.mcBackground.ignoresSafeArea()

            GeometryReader { geo in
                Circle()
                    .fill(Color.mcPrimary.opacity(0.15))
                    .frame(width: geo.size.width * 0.8)
                    .blur(radius: 80)
                    .offset(x: -geo.size.width * 0.2, y: -geo.size.height * 0.1)

                Circle()
                    .fill(Color.mcSecondary.opacity(0.1))
                    .frame(width: geo.size.width * 0.6)
                    .blur(radius: 60)
                    .offset(x: geo.size.width * 0.3, y: geo.size.height * 0.4)
            }

            VStack(spacing: 0) {
                // Progress bar
                if viewModel.currentStep != .welcome && viewModel.currentStep != .complete {
                    ProgressView(value: viewModel.currentStep.progress)
                        .tint(.mcPrimary)
                        .padding(.horizontal, 40)
                        .padding(.top, 16)
                }

                // Content
                TabView(selection: $viewModel.currentStep) {
                    WelcomeStep(viewModel: viewModel)
                        .tag(OnboardingViewModel.OnboardingStep.welcome)

                    ProfileStep(viewModel: viewModel)
                        .tag(OnboardingViewModel.OnboardingStep.profile)

                    InterestsStep(viewModel: viewModel)
                        .tag(OnboardingViewModel.OnboardingStep.interests)

                    PartnerConnectStep(viewModel: viewModel)
                        .tag(OnboardingViewModel.OnboardingStep.partnerConnect)

                    PermissionsStep(viewModel: viewModel)
                        .tag(OnboardingViewModel.OnboardingStep.permissions)

                    CompleteStep(viewModel: viewModel, onComplete: {
                        viewModel.completeOnboarding(modelContext: modelContext)
                        onComplete()
                    })
                    .tag(OnboardingViewModel.OnboardingStep.complete)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: viewModel.currentStep)
            }
        }
    }
}

// MARK: - Welcome Step

private struct WelcomeStep: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 16) {
                Text("💕")
                    .font(.system(size: 80))

                Text("Manception")
                    .font(AppFont.title(36))
                    .foregroundColor(.mcTextPrimary)

                Text("Plant the seed of\ngreat date planning")
                    .font(AppFont.body(18))
                    .foregroundColor(.mcTextSecondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            VStack(spacing: 16) {
                FeatureRow(icon: "lightbulb.fill", color: .mcAccent, text: "Share date ideas with your partner")
                FeatureRow(icon: "sparkles", color: .mcSecondary, text: "AI crafts personalized plans from your ideas")
                FeatureRow(icon: "calendar", color: .mcInfo, text: "Syncs with your calendar for perfect timing")
                FeatureRow(icon: "heart.fill", color: .mcPrimary, text: "Both partners contribute and grow together")
            }
            .padding(.horizontal, 32)

            Spacer()

            Button("Get Started") {
                viewModel.nextStep()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
        }
    }
}

private struct FeatureRow: View {
    let icon: String
    let color: Color
    let text: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.15))
                .clipShape(Circle())

            Text(text)
                .font(AppFont.body(15))
                .foregroundColor(.mcTextPrimary)

            Spacer()
        }
    }
}

// MARK: - Profile Step

private struct ProfileStep: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: 32) {
            Spacer().frame(height: 40)

            VStack(spacing: 8) {
                Text("About You")
                    .font(AppFont.title())
                    .foregroundColor(.mcTextPrimary)

                Text("Let's set up your profile")
                    .font(AppFont.body())
                    .foregroundColor(.mcTextSecondary)
            }

            // Avatar picker
            VStack(spacing: 12) {
                Text(viewModel.selectedAvatar)
                    .font(.system(size: 60))
                    .frame(width: 100, height: 100)
                    .background(Color.mcSurfaceLight)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.mcPrimary.opacity(0.5), lineWidth: 2))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(viewModel.avatarOptions, id: \.self) { emoji in
                            Text(emoji)
                                .font(.system(size: 28))
                                .frame(width: 48, height: 48)
                                .background(
                                    viewModel.selectedAvatar == emoji
                                    ? Color.mcPrimary.opacity(0.3)
                                    : Color.mcSurfaceLight
                                )
                                .clipShape(Circle())
                                .overlay(
                                    Circle().stroke(
                                        viewModel.selectedAvatar == emoji ? Color.mcPrimary : Color.clear,
                                        lineWidth: 2
                                    )
                                )
                                .onTapGesture {
                                    viewModel.selectedAvatar = emoji
                                }
                        }
                    }
                    .padding(.horizontal, 32)
                }
            }

            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Your Name")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextSecondary)

                    TextField("Enter your name", text: $viewModel.userName)
                        .textFieldStyle(ManceptionTextFieldStyle())
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Partner's Name")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextSecondary)

                    TextField("Enter their name", text: $viewModel.partnerName)
                        .textFieldStyle(ManceptionTextFieldStyle())
                }
            }
            .padding(.horizontal, 32)

            Spacer()

            HStack(spacing: 16) {
                Button("Back") {
                    viewModel.previousStep()
                }
                .buttonStyle(SecondaryButtonStyle())

                Button("Next") {
                    viewModel.nextStep()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!viewModel.canProceed)
                .opacity(viewModel.canProceed ? 1 : 0.5)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
        }
    }
}

// MARK: - Interests Step

private struct InterestsStep: View {
    @Bindable var viewModel: OnboardingViewModel
    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        VStack(spacing: 24) {
            Spacer().frame(height: 40)

            VStack(spacing: 8) {
                Text("Your Interests")
                    .font(AppFont.title())
                    .foregroundColor(.mcTextPrimary)

                Text("Select what you enjoy\n(pick at least one)")
                    .font(AppFont.body())
                    .foregroundColor(.mcTextSecondary)
                    .multilineTextAlignment(.center)
            }

            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(InterestCategory.allCases) { category in
                        InterestChip(
                            category: category,
                            isSelected: viewModel.selectedInterests.contains(category),
                            onTap: {
                                if viewModel.selectedInterests.contains(category) {
                                    viewModel.selectedInterests.remove(category)
                                } else {
                                    viewModel.selectedInterests.insert(category)
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 24)
            }

            HStack(spacing: 16) {
                Button("Back") {
                    viewModel.previousStep()
                }
                .buttonStyle(SecondaryButtonStyle())

                Button("Next") {
                    viewModel.nextStep()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!viewModel.canProceed)
                .opacity(viewModel.canProceed ? 1 : 0.5)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
        }
    }
}

private struct InterestChip: View {
    let category: InterestCategory
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: category.icon)
                    .font(.system(size: 16))

                Text(category.rawValue)
                    .font(AppFont.caption())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundColor(isSelected ? .white : .mcTextSecondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.mcPrimary.opacity(0.3) : Color.mcSurfaceLight)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.mcPrimary : Color.white.opacity(0.06), lineWidth: 1)
                    )
            )
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}

// MARK: - Partner Connect Step

private struct PartnerConnectStep: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: 32) {
            Spacer().frame(height: 40)

            VStack(spacing: 8) {
                Text("Connect Partner")
                    .font(AppFont.title())
                    .foregroundColor(.mcTextPrimary)

                Text("Share ideas back and forth")
                    .font(AppFont.body())
                    .foregroundColor(.mcTextSecondary)
            }

            VStack(spacing: 24) {
                // Your code to share
                VStack(spacing: 12) {
                    Text("Your Partner Code")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextSecondary)

                    Text(viewModel.partnerCode.isEmpty ? "------" : viewModel.partnerCode)
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                        .foregroundColor(.mcPrimary)
                        .kerning(6)
                        .padding(.vertical, 16)
                        .frame(maxWidth: .infinity)
                        .background(Color.mcSurfaceLight)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Text("Share this code with your partner")
                        .font(AppFont.caption())
                        .foregroundColor(.mcTextMuted)
                }

                Divider()
                    .background(Color.mcTextMuted.opacity(0.3))

                // Enter partner's code
                VStack(spacing: 12) {
                    Text("Have a code from your partner?")
                        .font(AppFont.label())
                        .foregroundColor(.mcTextSecondary)

                    TextField("Enter 6-digit code", text: $viewModel.enteredPartnerCode)
                        .textFieldStyle(ManceptionTextFieldStyle())
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()

                    if let error = viewModel.linkingError {
                        Text(error)
                            .font(AppFont.caption())
                            .foregroundColor(.mcError)
                    }

                    if viewModel.isLinkingPartner {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.mcSuccess)
                            Text("Connected to \(viewModel.partnerName)!")
                                .font(AppFont.body())
                                .foregroundColor(.mcSuccess)
                        }
                    }

                    if !viewModel.enteredPartnerCode.isEmpty && !viewModel.isLinkingPartner {
                        Button("Link Partner") {
                            Task {
                                await viewModel.linkPartner()
                            }
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        .disabled(viewModel.isLoading)
                    }
                }
            }
            .padding(.horizontal, 32)

            Spacer()

            HStack(spacing: 16) {
                Button("Back") {
                    viewModel.previousStep()
                }
                .buttonStyle(SecondaryButtonStyle())

                Button(viewModel.isLinkingPartner || !viewModel.enteredPartnerCode.isEmpty ? "Next" : "Skip for Now") {
                    viewModel.nextStep()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
        }
        .onAppear {
            if viewModel.partnerCode.isEmpty {
                viewModel.partnerCode = UserProfile.generatePartnerCode()
            }
        }
    }
}

// MARK: - Permissions Step

private struct PermissionsStep: View {
    @Bindable var viewModel: OnboardingViewModel
    @State private var calendarGranted = false
    @State private var notificationsGranted = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer().frame(height: 40)

            VStack(spacing: 8) {
                Text("Permissions")
                    .font(AppFont.title())
                    .foregroundColor(.mcTextPrimary)

                Text("These help us plan the perfect date")
                    .font(AppFont.body())
                    .foregroundColor(.mcTextSecondary)
            }

            VStack(spacing: 16) {
                PermissionCard(
                    icon: "calendar",
                    iconColor: .mcInfo,
                    title: "Calendar Access",
                    description: "Find free time for dates and add plans to your calendar",
                    isGranted: calendarGranted,
                    action: {
                        calendarGranted = await CalendarService.shared.requestAccess()
                    }
                )

                PermissionCard(
                    icon: "bell.fill",
                    iconColor: .mcAccent,
                    title: "Notifications",
                    description: "Get alerted when your partner shares ideas or plans are ready",
                    isGranted: notificationsGranted,
                    action: {
                        notificationsGranted = await NotificationService.shared.requestAuthorization()
                    }
                )
            }
            .padding(.horizontal, 24)

            Spacer()

            HStack(spacing: 16) {
                Button("Back") {
                    viewModel.previousStep()
                }
                .buttonStyle(SecondaryButtonStyle())

                Button("Next") {
                    viewModel.nextStep()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
        }
    }
}

private struct PermissionCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let description: String
    let isGranted: Bool
    let action: () async -> Bool

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(iconColor)
                .frame(width: 48, height: 48)
                .background(iconColor.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppFont.label())
                    .foregroundColor(.mcTextPrimary)

                Text(description)
                    .font(AppFont.caption(12))
                    .foregroundColor(.mcTextSecondary)
                    .lineLimit(2)
            }

            Spacer()

            if isGranted {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.mcSuccess)
            } else {
                Button("Enable") {
                    Task { _ = await action() }
                }
                .font(AppFont.label())
                .foregroundColor(.mcPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.mcPrimary.opacity(0.15))
                .clipShape(Capsule())
            }
        }
        .padding(16)
        .cardStyle()
    }
}

// MARK: - Complete Step

private struct CompleteStep: View {
    let viewModel: OnboardingViewModel
    let onComplete: () -> Void
    @State private var showConfetti = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 20) {
                Text(viewModel.selectedAvatar)
                    .font(.system(size: 80))
                    .scaleEffect(showConfetti ? 1 : 0.5)
                    .opacity(showConfetti ? 1 : 0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.5), value: showConfetti)

                Text("You're All Set!")
                    .font(AppFont.title(32))
                    .foregroundColor(.mcTextPrimary)
                    .opacity(showConfetti ? 1 : 0)
                    .offset(y: showConfetti ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.2), value: showConfetti)

                Text("Start sharing ideas and let\nManception do the rest")
                    .font(AppFont.body(18))
                    .foregroundColor(.mcTextSecondary)
                    .multilineTextAlignment(.center)
                    .opacity(showConfetti ? 1 : 0)
                    .offset(y: showConfetti ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.4), value: showConfetti)
            }

            VStack(spacing: 12) {
                SummaryRow(label: "Name", value: viewModel.userName)
                if !viewModel.partnerName.isEmpty {
                    SummaryRow(label: "Partner", value: viewModel.partnerName)
                }
                SummaryRow(label: "Interests", value: "\(viewModel.selectedInterests.count) selected")
            }
            .padding(.horizontal, 40)
            .opacity(showConfetti ? 1 : 0)
            .animation(.easeOut(duration: 0.5).delay(0.6), value: showConfetti)

            Spacer()

            Button("Start Planning") {
                onComplete()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
            .opacity(showConfetti ? 1 : 0)
            .animation(.easeOut(duration: 0.5).delay(0.8), value: showConfetti)
        }
        .onAppear {
            showConfetti = true
        }
    }
}

private struct SummaryRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(AppFont.caption())
                .foregroundColor(.mcTextMuted)
            Spacer()
            Text(value)
                .font(AppFont.label())
                .foregroundColor(.mcTextPrimary)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Custom Text Field Style

struct ManceptionTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(16)
            .background(Color.mcSurfaceLight)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
            .foregroundColor(.mcTextPrimary)
            .tint(.mcPrimary)
    }
}

#Preview {
    OnboardingView(onComplete: {})
        .modelContainer(for: [UserProfile.self], inMemory: true)
}
