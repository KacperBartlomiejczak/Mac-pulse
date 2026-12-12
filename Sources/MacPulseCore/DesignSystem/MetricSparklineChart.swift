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

    public init(
        values: [Double],
        yDomain: ClosedRange<Double> = 0...100
    ) {
        self.points = values.enumerated().map { index, value in
            MetricSparklinePoint(id: index, value: value)
        }
        self.yDomain = yDomain
    }

    public var body: some View {
        Chart(points) { point in
            AreaMark(
                x: .value("Sample", point.id),
                y: .value("Value", point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(ThemeColors.chartAreaGradient)

            LineMark(
                x: .value("Sample", point.id),
                y: .value("Value", point.value)
            )
            .interpolationMethod(.catmullRom)
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            .foregroundStyle(ThemeColors.brandHorizontalGradient)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: yDomain)
        .chartLegend(.hidden)
        .shadow(color: ThemeColors.brandGlowColor.opacity(0.28), radius: 12, x: 0, y: 2)
        .accessibilityHidden(true)
    }
}
