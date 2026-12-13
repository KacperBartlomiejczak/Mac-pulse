import Charts
import SwiftUI

public struct MetricSparklinePoint: Identifiable, Sendable, Equatable {
    public let id: Int
    public let value: Double

    public init(id: Int, value: Double) {
        self.id = id
        self.value = value
    }
}

public struct MetricSparklineChart: View {
    private let points: [MetricSparklinePoint]
    private let yDomain: ClosedRange<Double>
    private let forceDarkBrandStyle: Bool

    public init(
        values: [Double],
        yDomain: ClosedRange<Double> = 0...100,
        forceDarkBrandStyle: Bool = false
    ) {
        self.points = values.enumerated().map { index, value in
            MetricSparklinePoint(id: index, value: value)
        }
        self.yDomain = yDomain
        self.forceDarkBrandStyle = forceDarkBrandStyle
    }

    private var areaStyle: LinearGradient {
        if forceDarkBrandStyle {
            return LinearGradient(
                colors: [Color(hex: 0x8B5CF6).opacity(0.28), Color(hex: 0x3B82F6).opacity(0.06), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        return ThemeColors.chartAreaGradient
    }

    private var lineStyle: LinearGradient {
        if forceDarkBrandStyle {
            return LinearGradient(
                colors: [Color(hex: 0x8B5CF6), Color(hex: 0x6366F1), Color(hex: 0x3B82F6)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        return ThemeColors.brandHorizontalGradient
    }

    private var glowColor: Color {
        forceDarkBrandStyle ? Color(hex: 0x7C3AED) : ThemeColors.brandGlowColor
    }

    public var body: some View {
        Chart(points) { point in
            AreaMark(
                x: .value("Sample", point.id),
                y: .value("Value", point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(areaStyle)

            LineMark(
                x: .value("Sample", point.id),
                y: .value("Value", point.value)
            )
            .interpolationMethod(.catmullRom)
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            .foregroundStyle(lineStyle)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: yDomain)
        .chartLegend(.hidden)
        .shadow(color: glowColor.opacity(0.28), radius: 12, x: 0, y: 2)
        .accessibilityHidden(true)
    }
}
