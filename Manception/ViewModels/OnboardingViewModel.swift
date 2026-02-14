import SwiftUI
import SwiftData

@Observable
final class OnboardingViewModel {
    var currentStep: OnboardingStep = .welcome
    var userName: String = ""
    var partnerName: String = ""
    var selectedAvatar: String = "💕"
    var selectedInterests: Set<InterestCategory> = []
    var partnerCode: String = ""
    var enteredPartnerCode: String = ""
    var isLinkingPartner: Bool = false
    var linkingError: String?
    var isLoading: Bool = false

    let avatarOptions = ["💕", "🌹", "✨", "🌙", "🔥", "💫", "🦋", "🌸", "💎", "🌊", "🍷", "🎭"]

    enum OnboardingStep: Int, CaseIterable {
        case welcome = 0
        case profile = 1
        case interests = 2
        case partnerConnect = 3
        case permissions = 4
        case complete = 5

        var title: String {
            switch self {
            case .welcome: return "Welcome"
            case .profile: return "Your Profile"
            case .interests: return "Your Interests"
            case .partnerConnect: return "Connect Partner"
            case .permissions: return "Permissions"
            case .complete: return "All Set!"
            }
        }

        var progress: Double {
            Double(rawValue) / Double(Self.allCases.count - 1)
        }
    }

    var canProceed: Bool {
        switch currentStep {
        case .welcome:
            return true
        case .profile:
            return !userName.trimmingCharacters(in: .whitespaces).isEmpty
        case .interests:
            return !selectedInterests.isEmpty
        case .partnerConnect:
            return true // Can skip
        case .permissions:
            return true // Can skip
        case .complete:
            return true
        }
    }

    func nextStep() {
        guard let nextIndex = OnboardingStep(rawValue: currentStep.rawValue + 1) else { return }
        withAnimation(.easeInOut(duration: 0.3)) {
            currentStep = nextIndex
        }
    }

    func previousStep() {
        guard let prevIndex = OnboardingStep(rawValue: currentStep.rawValue - 1) else { return }
        withAnimation(.easeInOut(duration: 0.3)) {
            currentStep = prevIndex
        }
    }

    func completeOnboarding(modelContext: ModelContext) {
        let profile = UserProfile(
            name: userName.trimmingCharacters(in: .whitespaces),
            partnerName: partnerName.trimmingCharacters(in: .whitespaces),
            avatarEmoji: selectedAvatar
        )

        for category in selectedInterests {
            let interest = Interest(
                name: category.rawValue,
                category: category,
                addedBy: .me
            )
            profile.interests.append(interest)
        }

        if !enteredPartnerCode.isEmpty {
            profile.linkedPartnerCode = enteredPartnerCode.uppercased()
        }

        profile.isOnboarded = true
        partnerCode = profile.partnerCode

        modelContext.insert(profile)
        try? modelContext.save()
    }

    func linkPartner() async {
        isLoading = true
        linkingError = nil

        let code = enteredPartnerCode.uppercased().trimmingCharacters(in: .whitespaces)
        guard code.count == 6 else {
            linkingError = "Partner code must be 6 characters"
            isLoading = false
            return
        }

        do {
            if let result = try await CloudKitService.shared.lookupPartnerCode(code) {
                partnerName = result.name
                isLinkingPartner = true
                linkingError = nil
            } else {
                linkingError = "No partner found with this code. Check and try again."
            }
        } catch {
            linkingError = "Could not connect. Please check your internet connection."
        }

        isLoading = false
    }
}
