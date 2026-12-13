import SwiftUI

public struct CompactInteractiveButtonStyle: ButtonStyle {
    private let isSelected: Bool
    private let showsIdleBackground: Bool
    private let cornerRadius: CGFloat

    public init(
        isSelected: Bool = false,
        showsIdleBackground: Bool = false,
        cornerRadius: CGFloat = ThemeSpacing.rowCornerRadius
    ) {
        self.isSelected = isSelected
        self.showsIdleBackground = showsIdleBackground
        self.cornerRadius = cornerRadius
    }

    public func makeBody(configuration: Configuration) -> some View {
        CompactInteractiveButtonBody(
            configuration: configuration,
            isSelected: isSelected,
            showsIdleBackground: showsIdleBackground,
            cornerRadius: cornerRadius
        )
    }
}

private struct CompactInteractiveButtonBody: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    let configuration: ButtonStyle.Configuration
    let isSelected: Bool
    let showsIdleBackground: Bool
    let cornerRadius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        configuration.label
            .background {
                if isSelected {
                    shape
                        .fill(ThemeColors.brandGradient.opacity(isHovered ? 0.34 : 0.28))
                        .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
                } else if isHovered && isEnabled {
                    shape
                        .fill(ThemeColors.bgSurfaceHover)
                        .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                } else if showsIdleBackground {
                    shape
                        .fill(ThemeColors.bgElevated)
                        .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                }
            }
            .contentShape(shape)
            .scaleEffect(configuration.isPressed && isEnabled && !reduceMotion ? 0.97 : 1.0)
            .opacity(isEnabled ? 1.0 : 0.55)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}
