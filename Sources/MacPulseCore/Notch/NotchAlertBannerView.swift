import SwiftUI

public struct NotchAlertBannerView: View {
    let alert: NotchAlert
    let additionalCount: Int
    let isCompact: Bool
    let onDismiss: () -> Void

    public init(
        alert: NotchAlert,
        additionalCount: Int = 0,
        isCompact: Bool = false,
        onDismiss: @escaping () -> Void
    ) {
        self.alert = alert
        self.additionalCount = additionalCount
        self.isCompact = isCompact
        self.onDismiss = onDismiss
    }

    private var accentColor: Color {
        switch alert.severity {
        case .critical:
            Color(hex: 0xF43F5E)
        case .elevated:
            Color(hex: 0xF59E0B)
        case .optimal:
            Color(hex: 0x22D3EE)
        }
    }

    public var body: some View {
        HStack(spacing: ThemeSpacing.xs) {
            Image(systemName: alert.systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(accentColor)
                .accessibilityHidden(true)

            Text(isCompact ? alert.detail : "\(alert.title) · \(alert.detail)")
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Color(hex: 0xF8FAFC))
                .lineLimit(1)
                .truncationMode(.tail)

            if additionalCount > 0 {
                Text("+\(additionalCount)")
                    .font(.system(size: 10, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color(hex: 0xF8FAFC))
                    .padding(.horizontal, ThemeSpacing.xxs)
                    .padding(.vertical, 2)
                    .background(accentColor.opacity(0.28), in: Capsule())
            }

            Spacer(minLength: 0)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color(hex: 0x94A3B8))
                    .frame(width: 20, height: 20)
                    .clipShape(.rect(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
            }
            .buttonStyle(NotchIconButtonStyle())
            .accessibilityLabel(L10n.text("Odrzuć alert", en: "Dismiss alert"))
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xxs)
        .frame(height: isCompact ? 28 : 32)
        .background(Color(hex: 0x121624))
        .clipShape(.rect(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                .strokeBorder(accentColor.opacity(0.45), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(alert.title): \(alert.detail)")
    }
}
