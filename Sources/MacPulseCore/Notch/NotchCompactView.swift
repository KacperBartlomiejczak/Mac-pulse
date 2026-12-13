import SwiftUI

public struct NotchCompactView: View {
    let snapshot: SystemSnapshot
    let cpuLoadLevel: ResourceLoadLevel
    let memoryLoadLevel: ResourceLoadLevel
    let centerGapWidth: CGFloat

    public init(
        snapshot: SystemSnapshot,
        cpuLoadLevel: ResourceLoadLevel,
        memoryLoadLevel: ResourceLoadLevel,
        centerGapWidth: CGFloat
    ) {
        self.snapshot = snapshot
        self.cpuLoadLevel = cpuLoadLevel
        self.memoryLoadLevel = memoryLoadLevel
        self.centerGapWidth = centerGapWidth
    }

    public var body: some View {
        HStack(spacing: 0) {
            // Left ear: CPU
            HStack(spacing: ThemeSpacing.xxs) {
                Circle()
                    .fill(statusColor(for: cpuLoadLevel))
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)

                Text("CPU")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x94A3B8))

                Text(ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent, decimals: 0))
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color(hex: 0xF8FAFC))
                    .lineLimit(1)
                    .fixedSize()
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.leading, ThemeSpacing.md)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("CPU \(ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent, decimals: 0))")

            // Center spacer aligned with hardware notch
            Spacer()
                .frame(width: centerGapWidth)

            // Right ear: RAM
            HStack(spacing: ThemeSpacing.xxs) {
                Text("RAM")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x94A3B8))

                Text(ByteFormatter.formatPercent(snapshot.memory.usagePercent, decimals: 0))
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color(hex: 0xF8FAFC))
                    .lineLimit(1)
                    .fixedSize()

                Circle()
                    .fill(statusColor(for: memoryLoadLevel))
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, ThemeSpacing.md)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("RAM \(ByteFormatter.formatPercent(snapshot.memory.usagePercent, decimals: 0))")
        }
        .padding(.horizontal, ThemeSpacing.xxs)
    }

    private func statusColor(for level: ResourceLoadLevel) -> Color {
        switch level {
        case .optimal:
            Color(hex: 0x22D3EE)
        case .elevated:
            Color(hex: 0xF59E0B)
        case .critical:
            Color(hex: 0xF43F5E)
        }
    }
}
