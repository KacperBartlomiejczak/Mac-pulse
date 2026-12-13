import MacPulseCore
import SwiftUI
import WidgetKit

struct MacPulseCPUWidget: Widget {
    let kind = "MacPulseCPUWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MacPulseTimelineProvider()) { entry in
            SingleMetricWidgetView(kind: .cpu, entry: entry)
        }
        .configurationDisplayName("MacPulse — CPU")
        .description("Obciążenie procesora oraz podział User / System w czasie rzeczywistym.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct MacPulseMemoryWidget: Widget {
    let kind = "MacPulseMemoryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MacPulseTimelineProvider()) { entry in
            SingleMetricWidgetView(kind: .memory, entry: entry)
        }
        .configurationDisplayName("MacPulse — RAM")
        .description("Zużycie pamięci fizycznej RAM w procentach i gigabajtach.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct MacPulseDiskWidget: Widget {
    let kind = "MacPulseDiskWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MacPulseTimelineProvider()) { entry in
            SingleMetricWidgetView(kind: .disk, entry: entry)
        }
        .configurationDisplayName("MacPulse — Dysk")
        .description("Zajętość dysku, wolne miejsce oraz transfer odczytu i zapisu.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct MacPulseNetworkWidget: Widget {
    let kind = "MacPulseNetworkWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MacPulseTimelineProvider()) { entry in
            SingleMetricWidgetView(kind: .network, entry: entry)
        }
        .configurationDisplayName("MacPulse — Sieć")
        .description("Bieżąca prędkość pobierania i wysyłania danych oraz łączny transfer.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct MacPulseOverviewWidget: Widget {
    let kind = "MacPulseOverviewWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MacPulseTimelineProvider()) { entry in
            OverviewWidgetView(entry: entry)
        }
        .configurationDisplayName("MacPulse — Wszystkie zasoby")
        .description("Zbiorczy podgląd CPU, RAM, Dysku i Sieci w jednym widgecie pulpitu.")
        .supportedFamilies([.systemMedium])
    }
}

@main
struct MacPulseWidgetsBundle: WidgetBundle {
    var body: some Widget {
        MacPulseCPUWidget()
        MacPulseMemoryWidget()
        MacPulseDiskWidget()
        MacPulseNetworkWidget()
        MacPulseOverviewWidget()
    }
}
