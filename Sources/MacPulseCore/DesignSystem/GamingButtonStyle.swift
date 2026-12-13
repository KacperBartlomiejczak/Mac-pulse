import SwiftUI

public enum GamingButtonVariant: Sendable {
    case primary
    case secondary
    case destructive
}

public struct GamingButtonStyle: ButtonStyle {
    private let variant: GamingButtonVariant
    private let fullWidth: Bool

    public init(variant: GamingButtonVariant = .primary, fullWidth: Bool = false) {
        self.variant = variant
        self.fullWidth = fullWidth
    }

    public func makeBody(configuration: Configuration) -> some View {
        GamingButtonBody(
            configuration: configuration,
            variant: variant,
            fullWidth: fullWidth
        )
    }
}

private struct GamingButtonBody: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    let configuration: ButtonStyle.Configuration
    let variant: GamingButtonVariant
    let fullWidth: Bool

    private var foregroundColor: Color {
        switch variant {
        case .primary:
            ThemeColors.textOnAccent
        case .secondary:
            ThemeColors.textSecondary
        case .destructive:
            ThemeColors.textPrimary
        }
    }

    var body: some View {
        let shape = RoundedRectangle(
            cornerRadius: ThemeSpacing.rowCornerRadius,
            style: .continuous
        )

        configuration.label
            .font(variant == .secondary ? ThemeTypography.caption : ThemeTypography.rowPrimary)
            .foregroundStyle(foregroundColor)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .background {
                switch variant {
                case .primary:
                    shape
                        .fill(ThemeColors.brandGradient)
                        .opacity(isHovered ? 0.94 : 1.0)
                case .secondary:
                    shape
                        .fill(isHovered ? ThemeColors.bgSurfaceHover : ThemeColors.bgElevated)
                        .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                case .destructive:
                    ZStack {
                        shape.fill(ThemeColors.bgElevated)
                        shape.fill(ThemeColors.statusCritical.opacity(isHovered ? 0.28 : 0.20))
                    }
                    .overlay(shape.strokeBorder(ThemeColors.statusCritical.opacity(0.55), lineWidth: 1))
                }
            }
            .clipShape(shape)
            .shadow(
                color: variant == .primary
                    ? ThemeColors.brandGlowColor.opacity(isHovered ? 0.35 : 0.28)
                    : .clear,
                radius: variant == .primary ? 12 : 0,
                x: 0,
                y: 2
            )
            .scaleEffect(configuration.isPressed && isEnabled && !reduceMotion ? 0.97 : 1.0)
            .opacity(isEnabled ? 1.0 : 0.45)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.14),
                value: configuration.isPressed
            )
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.14),
                value: isHovered
            )
            .onHover { hovering in
                isHovered = hovering
            }
    }
}
