import Testing
@testable import MacPulseCore

@Suite("ResourceLoadLevel")
struct ResourceLoadLevelTests {
    @Test("Maps percentage thresholds to semantic load levels", arguments: [
        (0.0, ResourceLoadLevel.optimal),
        (49.9, ResourceLoadLevel.optimal),
        (50.0, ResourceLoadLevel.elevated),
        (79.9, ResourceLoadLevel.elevated),
        (80.0, ResourceLoadLevel.critical),
        (100.0, ResourceLoadLevel.critical)
    ])
    func thresholdMapping(percentage: Double, expected: ResourceLoadLevel) {
        #expect(ResourceLoadLevel.from(percentage: percentage) == expected)
    }
}
