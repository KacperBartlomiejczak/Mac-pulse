import SwiftUI

public struct PlaceholderFeatureView: View {
    private let section: NavigationSection

    public init(section: NavigationSection) {
        self.section = section
    }

    public var body: some View {
        VStack(spacing: ThemeSpacing.md) {
            GlassCard(isHighlighted: true) {
                VStack(spacing: ThemeSpacing.sm) {
                    Image(systemName: section.systemImage)
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(ThemeColors.brandGradient)

                    Text(section.title)
                        .font(ThemeTypography.sectionTitle)
                        .foregroundStyle(ThemeColors.textPrimary)

                    Text(section.subtitle)
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(ThemeSpacing.lg)
            }
            .frame(maxWidth: 420)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemeColors.bgCanvas)
    }
}
