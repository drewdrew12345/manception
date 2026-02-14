import SwiftUI

struct AnimatedGradientBackground: View {
    @State private var animateGradient = false

    var body: some View {
        LinearGradient(
            colors: [
                Color.mcPrimary.opacity(0.15),
                Color.mcSecondary.opacity(0.1),
                Color.mcBackground,
                Color.mcSecondary.opacity(0.08),
                Color.mcPrimary.opacity(0.12)
            ],
            startPoint: animateGradient ? .topLeading : .bottomLeading,
            endPoint: animateGradient ? .bottomTrailing : .topTrailing
        )
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) {
                animateGradient.toggle()
            }
        }
    }
}

// MARK: - Pulse Animation

struct PulseAnimation: ViewModifier {
    @State private var isPulsing = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPulsing ? 1.05 : 1.0)
            .opacity(isPulsing ? 0.8 : 1.0)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    isPulsing = true
                }
            }
    }
}

// MARK: - Floating Hearts Animation

struct FloatingHeartsView: View {
    let count: Int
    @State private var hearts: [FloatingHeart] = []

    struct FloatingHeart: Identifiable {
        let id = UUID()
        var x: CGFloat
        var y: CGFloat
        var scale: CGFloat
        var opacity: Double
        var rotation: Double
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(hearts) { heart in
                    Image(systemName: "heart.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.mcPrimary.opacity(heart.opacity))
                        .scaleEffect(heart.scale)
                        .rotationEffect(.degrees(heart.rotation))
                        .position(x: heart.x, y: heart.y)
                }
            }
            .onAppear {
                for _ in 0..<count {
                    let heart = FloatingHeart(
                        x: CGFloat.random(in: 0...geo.size.width),
                        y: CGFloat.random(in: 0...geo.size.height),
                        scale: CGFloat.random(in: 0.3...0.8),
                        opacity: Double.random(in: 0.1...0.3),
                        rotation: Double.random(in: -30...30)
                    )
                    hearts.append(heart)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Loading Overlay

struct LoadingOverlay: View {
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                ProgressView()
                    .scaleEffect(1.3)
                    .tint(.mcPrimary)

                Text(message)
                    .font(AppFont.label())
                    .foregroundColor(.mcTextPrimary)
            }
            .padding(32)
            .glassBackground(cornerRadius: 20)
        }
    }
}

// MARK: - Empty State View

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var action: (() -> Void)?
    var actionTitle: String?

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(.mcTextMuted)

            Text(title)
                .font(AppFont.heading())
                .foregroundColor(.mcTextPrimary)

            Text(message)
                .font(AppFont.body(14))
                .foregroundColor(.mcTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            if let action = action, let actionTitle = actionTitle {
                Button(actionTitle, action: action)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 40)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

#Preview {
    ZStack {
        AnimatedGradientBackground()
        FloatingHeartsView(count: 10)
    }
}
