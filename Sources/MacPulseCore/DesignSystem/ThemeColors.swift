import AppKit
import SwiftUI

public enum ThemeColors {
    private static var isTranslucent: Bool { AppearanceMode.current.isTranslucent }

    // MARK: - Backgrounds & Surfaces
    public static var bgCanvas: Color {
        isTranslucent ? .clear : Color(hex: 0x0B0D14)
    }
    public static var bgElevated: Color {
        isTranslucent ? Color.primary.opacity(0.05) : Color(hex: 0x121624)
    }
    public static var bgSurfaceHover: Color {
        isTranslucent ? Color.primary.opacity(0.08) : Color(hex: 0x1A2035)
    }
    public static var borderSubtle: Color {
        isTranslucent ? Color.primary.opacity(0.10) : Color.white.opacity(0.08)
    }
    public static var borderAccent: Color {
        isTranslucent ? Color.accentColor.opacity(0.35) : Color(hex: 0x8B5CF6).opacity(0.35)
    }

    // MARK: - Brand Accents (gaming: Purple -> Blue, translucent: system accent)
    public static var accentPurple: Color {
        isTranslucent ? Color.accentColor : Color(hex: 0x8B5CF6)
    }
    public static var accentIndigo: Color {
        isTranslucent ? Color.accentColor : Color(hex: 0x6366F1)
    }
    public static var accentBlue: Color {
        isTranslucent ? Color.accentColor : Color(hex: 0x3B82F6)
    }
    public static var accentCyan: Color {
        isTranslucent ? Color.accentColor : Color(hex: 0x22D3EE)
    }
    /// W trybie przezroczystym brak poświaty.
    public static var brandGlowColor: Color {
        isTranslucent ? .clear : Color(hex: 0x7C3AED)
    }

    // MARK: - Semantic Status
    public static var statusOptimal: Color {
        isTranslucent ? Color(nsColor: .systemGreen) : Color(hex: 0x34D399)
    }
    public static var statusOptimalCyan: Color {
        isTranslucent ? Color(nsColor: .systemTeal) : Color(hex: 0x22D3EE)
    }
    public static var statusElevated: Color {
        isTranslucent ? Color(nsColor: .systemOrange) : Color(hex: 0xF59E0B)
    }
    public static var statusCritical: Color {
        isTranslucent ? Color(nsColor: .systemRed) : Color(hex: 0xF43F5E)
    }

    // MARK: - Typography
    public static var textPrimary: Color {
        isTranslucent ? Color(nsColor: .labelColor) : Color(hex: 0xF8FAFC)
    }
    public static var textSecondary: Color {
        isTranslucent ? Color(nsColor: .secondaryLabelColor) : Color(hex: 0x94A3B8)
    }
    public static var textTertiary: Color {
        isTranslucent ? Color(nsColor: .tertiaryLabelColor) : Color(hex: 0x64748B)
    }
    public static var textOnAccent: Color {
        isTranslucent ? .white : Color(hex: 0xF8FAFC)
    }

    // MARK: - Gradients
    public static var brandGradient: LinearGradient {
        if isTranslucent {
            return LinearGradient(
                colors: [Color.accentColor, Color.accentColor.opacity(0.8)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [accentPurple, accentIndigo, accentBlue],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public static var brandHorizontalGradient: LinearGradient {
        if isTranslucent {
            return LinearGradient(
                colors: [Color.accentColor, Color.accentColor.opacity(0.8)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        return LinearGradient(
            colors: [accentPurple, accentIndigo, accentBlue],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    public static var chartAreaGradient: LinearGradient {
        LinearGradient(
            colors: [
                accentPurple.opacity(isTranslucent ? 0.22 : 0.28),
                accentBlue.opacity(0.10),
                .clear
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

public extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}
