import Foundation

public struct NotchAlertEvaluator: Sendable {
    public let thresholds: NotchAlertThresholds

    private var highCPUSince: Date?
    private var dismissedUntil: [NotchAlertKind: Date] = [:]

    public init(thresholds: NotchAlertThresholds = .default) {
        self.thresholds = thresholds
    }

    public mutating func evaluate(
        snapshot: SystemSnapshot,
        unresponsiveApps: [String] = [],
        now: Date = Date()
    ) -> [NotchAlert] {
        var alerts: [NotchAlert] = []

        // 1. Sustained High CPU (> 90% for >= 15s)
        if snapshot.cpu.totalUsagePercent > thresholds.cpuPercent {
            if let start = highCPUSince {
                let elapsed = now.timeIntervalSince(start)
                if elapsed >= thresholds.cpuSustainedSeconds {
                    if !isDismissed(.highCPU, at: now) {
                        let formattedCPU = ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent, decimals: 0)
                        let seconds = Int(elapsed.rounded(.down))
                        alerts.append(
                            NotchAlert(
                                kind: .highCPU,
                                detail: L10n.text(
                                    "CPU \(formattedCPU) przez \(seconds) s",
                                    en: "CPU \(formattedCPU) for \(seconds)s"
                                ),
                                triggeredAt: start
                            )
                        )
                    }
                }
            } else {
                highCPUSince = now
            }
        } else {
            highCPUSince = nil
            dismissedUntil.removeValue(forKey: .highCPU)
        }

        // 2. Low Disk Space
        let isLowDisk = snapshot.disk.totalBytes > 0 && (
            snapshot.disk.freeBytes < thresholds.lowDiskFreeBytes
                || snapshot.disk.usagePercent >= thresholds.lowDiskUsagePercent
        )
        if isLowDisk {
            if !isDismissed(.lowDiskSpace, at: now) {
                let freeFormatted = ByteFormatter.formatBytes(snapshot.disk.freeBytes)
                alerts.append(
                    NotchAlert(
                        kind: .lowDiskSpace,
                        detail: L10n.text(
                            "Pozostało \(freeFormatted)",
                            en: "\(freeFormatted) remaining"
                        ),
                        triggeredAt: now
                    )
                )
            }
        } else {
            dismissedUntil.removeValue(forKey: .lowDiskSpace)
        }

        // 3. Low Battery (< 15% and discharging)
        let isLowBattery = snapshot.battery.isPresent
            && !snapshot.battery.isCharging
            && !snapshot.battery.isPluggedIn
            && snapshot.battery.chargePercent <= thresholds.lowBatteryPercent
        if isLowBattery {
            if !isDismissed(.lowBattery, at: now) {
                let percent = ByteFormatter.formatPercent(snapshot.battery.chargePercent, decimals: 0)
                alerts.append(
                    NotchAlert(
                        kind: .lowBattery,
                        detail: L10n.text(
                            "Bateria \(percent) — podłącz zasilacz",
                            en: "Battery \(percent) — plug in power"
                        ),
                        triggeredAt: now
                    )
                )
            }
        } else {
            dismissedUntil.removeValue(forKey: .lowBattery)
        }

        // 4. Unresponsive Application (Not Responding)
        let cleanedApps = unresponsiveApps
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if let firstApp = cleanedApps.first {
            if !isDismissed(.unresponsiveApp, at: now) {
                let detail: String
                if cleanedApps.count == 1 {
                    detail = L10n.text(
                        "\(firstApp) nie odpowiada",
                        en: "\(firstApp) is not responding"
                    )
                } else {
                    detail = L10n.text(
                        "\(firstApp) i \(cleanedApps.count - 1) inne",
                        en: "\(firstApp) +\(cleanedApps.count - 1) more"
                    )
                }
                alerts.append(
                    NotchAlert(
                        kind: .unresponsiveApp,
                        detail: detail,
                        triggeredAt: now
                    )
                )
            }
        } else {
            dismissedUntil.removeValue(forKey: .unresponsiveApp)
        }

        return alerts.sorted { lhs, rhs in
            lhs.kind.priority > rhs.kind.priority
        }
    }

    public mutating func dismiss(_ kind: NotchAlertKind, at now: Date = Date()) {
        dismissedUntil[kind] = now.addingTimeInterval(thresholds.dismissCooldownSeconds)
    }

    public mutating func reset() {
        highCPUSince = nil
        dismissedUntil.removeAll()
    }

    private func isDismissed(_ kind: NotchAlertKind, at now: Date) -> Bool {
        guard let expiry = dismissedUntil[kind] else { return false }
        return now < expiry
    }
}
