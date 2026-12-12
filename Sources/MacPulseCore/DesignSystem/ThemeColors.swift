import SwiftUI

public enum ThemeColors {
    // MARK: - Backgrounds & Surfaces
    public static let bgCanvas = Color(hex: 0x0B0D14)
    public static let bgElevated = Color(hex: 0x121624)
    public static let bgSurfaceHover = Color(hex: 0x1A2035)
    public static let borderSubtle = Color.white.opacity(0.08)
    public static let borderAccent = Color(hex: 0x8B5CF6).opacity(0.35)

    // MARK: - Brand Gaming Accents (Purple -> Blue)
    public static let accentPurple = Color(hex: 0x8B5CF6)
    public static let accentIndigo = Color(hex: 0x6366F1)
    public static let accentBlue = Color(hex: 0x3B82F6)
    public static let accentCyan = Color(hex: 0x22D3EE)
    public static let brandGlowColor = Color(hex: 0x7C3AED)

    // MARK: - Semantic Status
    public static let statusOptimal = Color(hex: 0x34D399)
    public static let statusOptimalCyan = Color(hex: 0x22D3EE)
    public static let statusElevated = Color(hex: 0xF59E0B)
    public static let statusCritical = Color(hex: 0xF43F5E)

    // MARK: - Typography
    public static let textPrimary = Color(hex: 0xF8FAFC)
    public static let textSecondary = Color(hex: 0x94A3B8)
    public static let textTertiary = Color(hex: 0x64748B)

    // MARK: - Gradients
    public static let brandGradient = LinearGradient(
        colors: [accentPurple, accentIndigo, accentBlue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let brandHorizontalGradient = LinearGradient(
        colors: [accentPurple, accentIndigo, accentBlue],
        startPoint: .leading,
        endPoint: .trailing
    )

    public static let chartAreaGradient = LinearGradient(
        colors: [
            accentPurple.opacity(0.28),
            accentBlue.opacity(0.10),
            .clear
        ],
        startPoint: .top,
        endPoint: .bottom
    )
}

public extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}
