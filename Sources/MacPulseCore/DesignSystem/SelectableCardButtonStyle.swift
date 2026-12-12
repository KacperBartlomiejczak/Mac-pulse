import SwiftUI

public struct SelectableCardButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let isSelected: Bool
    private let cornerRadius: CGFloat
    private let unselectedBackground: Color

    public init(
        isSelected: Bool,
        cornerRadius: CGFloat = ThemeSpacing.controlCornerRadius,
        unselectedBackground: Color = ThemeColors.bgCanvas.opacity(0.4)
    ) {
        self.isSelected = isSelected
        self.cornerRadius = cornerRadius
        self.unselectedBackground = unselectedBackground
    }

    public func makeBody(configuration: Configuration) -> some View {
        SelectableCardButtonBody(
            configuration: configuration,
            isSelected: isSelected,
            cornerRadius: cornerRadius,
            unselectedBackground: unselectedBackground,
            reduceMotion: reduceMotion
        )
    }
}

private struct SelectableCardButtonBody: View {
    @State private var isHovered = false

    let configuration: ButtonStyle.Configuration
    let isSelected: Bool
    let cornerRadius: CGFloat
    let unselectedBackground: Color
    let reduceMotion: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        configuration.label
            .background {
                if isSelected {
                    shape.fill(ThemeColors.brandGradient.opacity(isHovered ? 0.28 : 0.20))
                } else if isHovered {
                    shape.fill(ThemeColors.bgSurfaceHover)
                } else {
                    shape.fill(unselectedBackground)
                }
            }
            .overlay {
                shape.strokeBorder(
                    isSelected ? ThemeColors.borderAccent : ThemeColors.borderSubtle,
                    lineWidth: 1
                )
            }
            .clipShape(shape)
            .contentShape(shape)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1.0)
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
