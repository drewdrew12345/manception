import SwiftUI

// MARK: - Color Palette

extension Color {
    // Primary brand colors
    static let mcPrimary = Color(hex: "E25175")
    static let mcSecondary = Color(hex: "7C3AED")
    static let mcAccent = Color(hex: "F59E0B")

    // Backgrounds
    static let mcBackground = Color(hex: "0F0B1E")
    static let mcSurface = Color(hex: "1A1333")
    static let mcSurfaceLight = Color(hex: "251D42")
    static let mcCard = Color(hex: "1E1738")

    // Text
    static let mcTextPrimary = Color.white
    static let mcTextSecondary = Color(hex: "A3A0B5")
    static let mcTextMuted = Color(hex: "6B6880")

    // Semantic
    static let mcSuccess = Color(hex: "10B981")
    static let mcWarning = Color(hex: "F59E0B")
    static let mcError = Color(hex: "EF4444")
    static let mcInfo = Color(hex: "3B82F6")

    // Gradients
    static let mcGradientStart = Color(hex: "E25175")
    static let mcGradientEnd = Color(hex: "7C3AED")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Brand Gradients

extension LinearGradient {
    static let mcPrimaryGradient = LinearGradient(
        colors: [.mcGradientStart, .mcGradientEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let mcWarmGradient = LinearGradient(
        colors: [Color(hex: "F59E0B"), Color(hex: "E25175")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let mcCoolGradient = LinearGradient(
        colors: [Color(hex: "3B82F6"), Color(hex: "7C3AED")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let mcSurfaceGradient = LinearGradient(
        colors: [Color.mcSurface, Color.mcSurface.opacity(0.8)],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - View Modifiers

struct GlassBackground: ViewModifier {
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
    }
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.mcCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.white.opacity(0.06), lineWidth: 1)
                    )
            )
            .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient.mcPrimaryGradient
                    .opacity(configuration.isPressed ? 0.8 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .mcPrimary.opacity(0.4), radius: configuration.isPressed ? 4 : 8, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.mcPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.mcPrimary.opacity(0.5), lineWidth: 1.5)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.mcPrimary.opacity(configuration.isPressed ? 0.15 : 0.05))
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - View Extensions

extension View {
    func glassBackground(cornerRadius: CGFloat = 16) -> some View {
        modifier(GlassBackground(cornerRadius: cornerRadius))
    }

    func cardStyle() -> some View {
        modifier(CardStyle())
    }

    func shimmer(isActive: Bool = true) -> some View {
        modifier(ShimmerModifier(isActive: isActive))
    }
}

struct ShimmerModifier: ViewModifier {
    let isActive: Bool
    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    if isActive {
                        LinearGradient(
                            colors: [
                                .clear,
                                .white.opacity(0.1),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geo.size.width * 0.6)
                        .offset(x: -geo.size.width * 0.3 + phase * (geo.size.width * 1.6))
                        .onAppear {
                            withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                                phase = 1
                            }
                        }
                    }
                }
                .clipped()
            )
    }
}

// MARK: - Typography

struct AppFont {
    static func title(_ size: CGFloat = 28) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func heading(_ size: CGFloat = 22) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }

    static func body(_ size: CGFloat = 16) -> Font {
        .system(size: size, weight: .regular, design: .rounded)
    }

    static func caption(_ size: CGFloat = 13) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }

    static func label(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
}
