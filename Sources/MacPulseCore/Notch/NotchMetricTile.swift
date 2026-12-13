import SwiftUI

public struct NotchMetricTile: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let title: String
    let systemImage: String
    let primaryValue: String
    let subtitle: String
    let progress: Double?
    let loadLevel: ResourceLoadLevel

    public init(
        title: String,
        systemImage: String,
        primaryValue: String,
        subtitle: String,
        progress: Double?,
        loadLevel: ResourceLoadLevel
    ) {
        self.title = title
        self.systemImage = systemImage
        self.primaryValue = primaryValue
        self.subtitle = subtitle
        self.progress = progress
        self.loadLevel = loadLevel
    }

    private var brandGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x8B5CF6), Color(hex: 0x6366F1), Color(hex: 0x3B82F6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(iconStyle)

                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(Color(hex: 0x94A3B8))

                Spacer(minLength: 0)

                Circle()
                    .fill(statusColor)
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)
            }

            HStack(alignment: .firstTextBaseline, spacing: ThemeSpacing.xxs) {
                Text(primaryValue)
                    .font(.system(size: 18, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color(hex: 0xF8FAFC))
                    .lineLimit(1)

                Spacer(minLength: 0)

                Text(subtitle)
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color(hex: 0x94A3B8))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            if let progress {
                GeometryReader { proxy in
                    let clamped = min(max(progress, 0), 1)
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.08))

                        Capsule()
                            .fill(barFillStyle)
                            .frame(width: max(4, proxy.size.width * clamped))
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: clamped)
                    }
                }
                .frame(height: 4)
            }
        }
        .padding(ThemeSpacing.sm)
        .background(Color(hex: 0x121624))
        .clipShape(.rect(cornerRadius: ThemeSpacing.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ThemeSpacing.cardCornerRadius, style: .continuous)
                .strokeBorder(
                    loadLevel == .critical ? Color(hex: 0xF43F5E).opacity(0.45) : Color.white.opacity(0.08),
                    lineWidth: 1
                )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(primaryValue), \(subtitle)")
    }

    private var statusColor: Color {
        switch loadLevel {
        case .optimal:
            Color(hex: 0x22D3EE)
        case .elevated:
            Color(hex: 0xF59E0B)
        case .critical:
            Color(hex: 0xF43F5E)
        }
    }

    private var iconStyle: AnyShapeStyle {
        switch loadLevel {
        case .optimal:
            AnyShapeStyle(brandGradient)
        case .elevated:
            AnyShapeStyle(Color(hex: 0xF59E0B))
        case .critical:
            AnyShapeStyle(Color(hex: 0xF43F5E))
        }
    }

    private var barFillStyle: AnyShapeStyle {
        switch loadLevel {
        case .optimal:
            AnyShapeStyle(brandGradient)
        case .elevated:
            AnyShapeStyle(Color(hex: 0xF59E0B))
        case .critical:
            AnyShapeStyle(Color(hex: 0xF43F5E))
        }
    }
}
