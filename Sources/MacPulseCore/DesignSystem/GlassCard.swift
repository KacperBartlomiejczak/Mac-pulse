import SwiftUI

public struct GlassCard<Content: View>: View {
    private let isHighlighted: Bool
    private let content: Content

    public init(
        isHighlighted: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.isHighlighted = isHighlighted
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(
            cornerRadius: ThemeSpacing.cardCornerRadius,
            style: .continuous
        )

        content
            .padding(ThemeSpacing.md)
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(ThemeColors.bgElevated.opacity(0.65))
                }
            }
            .overlay {
                if isHighlighted {
                    shape.strokeBorder(ThemeColors.brandGradient.opacity(0.55), lineWidth: 1)
                } else {
                    shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                }
            }
            .clipShape(shape)
            .shadow(
                color: isHighlighted ? ThemeColors.brandGlowColor.opacity(0.28) : .clear,
                radius: isHighlighted ? 14 : 0,
                x: 0,
                y: 4
            )
    }
}
