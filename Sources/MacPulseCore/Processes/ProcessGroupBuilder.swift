import Foundation

public enum ProcessGroupBuilder {
    public static func buildRunningApplicationGroups(
        from processes: [ProcessEntry],
        searchQuery: String = "",
        sortField: ProcessSortField = .cpu,
        sortDirection: ProcessSortDirection = .descending
    ) -> [ProcessApplicationGroup] {
        let regularApps = processes.filter(\.isRegularApplication)
        guard !regularApps.isEmpty else { return [] }

        let byPID: [pid_t: ProcessEntry] = Dictionary(
            processes.map { ($0.pid, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let appPIDs = Set(regularApps.map(\.pid))

        var appByBundlePath: [String: pid_t] = [:]
        for app in regularApps {
            if let bundlePath = app.appBundlePath, !bundlePath.isEmpty {
                appByBundlePath[bundlePath] = app.pid
            }
        }

        var childrenByAppPID: [pid_t: [ProcessEntry]] = [:]
        for app in regularApps {
            childrenByAppPID[app.pid] = []
        }

        for process in processes where !appPIDs.contains(process.pid) {
            if let ownerPID = findOwnerApplicationPID(
                for: process,
                byPID: byPID,
                appPIDs: appPIDs,
                appByBundlePath: appByBundlePath
            ) {
                childrenByAppPID[ownerPID, default: []].append(process)
            }
        }

        let normalizedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        var groups: [ProcessApplicationGroup] = []
        groups.reserveCapacity(regularApps.count)

        for app in regularApps {
            let rawChildren = childrenByAppPID[app.pid] ?? []
            let sortedChildren = rawChildren.sorted { lhs, rhs in
                compareEntries(lhs, rhs, field: sortField, direction: sortDirection)
            }

            if normalizedQuery.isEmpty {
                groups.append(ProcessApplicationGroup(mainProcess: app, subprocesses: sortedChildren))
            } else if matches(app, query: normalizedQuery) {
                groups.append(ProcessApplicationGroup(mainProcess: app, subprocesses: sortedChildren))
            } else {
                let matchingChildren = sortedChildren.filter { matches($0, query: normalizedQuery) }
                if !matchingChildren.isEmpty {
                    groups.append(ProcessApplicationGroup(mainProcess: app, subprocesses: matchingChildren))
                }
            }
        }

        return groups.sorted { lhs, rhs in
            compareGroups(lhs, rhs, field: sortField, direction: sortDirection)
        }
    }

    private static func findOwnerApplicationPID(
        for process: ProcessEntry,
        byPID: [pid_t: ProcessEntry],
        appPIDs: Set<pid_t>,
        appByBundlePath: [String: pid_t]
    ) -> pid_t? {
        // 1. Walk up the parentPID chain to find an owning running app.
        var currentPPID = process.parentPID
        var visited = Set<pid_t>([process.pid])
        var depth = 0

        while currentPPID > 1 && depth < 16 && !visited.contains(currentPPID) {
            if appPIDs.contains(currentPPID) {
                return currentPPID
            }
            visited.insert(currentPPID)
            guard let parent = byPID[currentPPID] else { break }
            currentPPID = parent.parentPID
            depth += 1
        }

        // 2. Fallback: match XPC/helper processes launched by launchd from inside the .app bundle.
        if let bundlePath = process.appBundlePath, let ownerPID = appByBundlePath[bundlePath] {
            return ownerPID
        }

        return nil
    }

    private static func matches(_ entry: ProcessEntry, query: String) -> Bool {
        if entry.name.lowercased().contains(query) { return true }
        if String(entry.pid).contains(query) { return true }
        if let path = entry.executablePath?.lowercased(), path.contains(query) { return true }
        if let bundleID = entry.bundleIdentifier?.lowercased(), bundleID.contains(query) { return true }
        return false
    }

    private static func compareGroups(
        _ lhs: ProcessApplicationGroup,
        _ rhs: ProcessApplicationGroup,
        field: ProcessSortField,
        direction: ProcessSortDirection
    ) -> Bool {
        let ascending = direction == .ascending

        switch field {
        case .name:
            let order = lhs.mainProcess.name.localizedCaseInsensitiveCompare(rhs.mainProcess.name)
            if order != .orderedSame {
                return ascending ? order == .orderedAscending : order == .orderedDescending
            }
            return lhs.id < rhs.id

        case .cpu:
            if lhs.totalCPUPercent != rhs.totalCPUPercent {
                return ascending ? lhs.totalCPUPercent < rhs.totalCPUPercent : lhs.totalCPUPercent > rhs.totalCPUPercent
            }
            return lhs.id < rhs.id

        case .energy:
            if lhs.totalEnergyImpact != rhs.totalEnergyImpact {
                return ascending ? lhs.totalEnergyImpact < rhs.totalEnergyImpact : lhs.totalEnergyImpact > rhs.totalEnergyImpact
            }
            return lhs.id < rhs.id

        case .memory:
            if lhs.totalMemoryBytes != rhs.totalMemoryBytes {
                return ascending ? lhs.totalMemoryBytes < rhs.totalMemoryBytes : lhs.totalMemoryBytes > rhs.totalMemoryBytes
            }
            return lhs.id < rhs.id

        case .disk:
            if lhs.totalDiskBytesPerSecond != rhs.totalDiskBytesPerSecond {
                return ascending
                    ? lhs.totalDiskBytesPerSecond < rhs.totalDiskBytesPerSecond
                    : lhs.totalDiskBytesPerSecond > rhs.totalDiskBytesPerSecond
            }
            return lhs.id < rhs.id

        case .network:
            if lhs.totalNetworkBytesPerSecond != rhs.totalNetworkBytesPerSecond {
                return ascending
                    ? lhs.totalNetworkBytesPerSecond < rhs.totalNetworkBytesPerSecond
                    : lhs.totalNetworkBytesPerSecond > rhs.totalNetworkBytesPerSecond
            }
            return lhs.id < rhs.id
        }
    }

    private static func compareEntries(
        _ lhs: ProcessEntry,
        _ rhs: ProcessEntry,
        field: ProcessSortField,
        direction: ProcessSortDirection
    ) -> Bool {
        let ascending = direction == .ascending

        switch field {
        case .name:
            let order = lhs.name.localizedCaseInsensitiveCompare(rhs.name)
            if order != .orderedSame {
                return ascending ? order == .orderedAscending : order == .orderedDescending
            }
            return lhs.pid < rhs.pid

        case .cpu:
            if lhs.cpuPercent != rhs.cpuPercent {
                return ascending ? lhs.cpuPercent < rhs.cpuPercent : lhs.cpuPercent > rhs.cpuPercent
            }
            return lhs.pid < rhs.pid

        case .energy:
            if lhs.energyImpact != rhs.energyImpact {
                return ascending ? lhs.energyImpact < rhs.energyImpact : lhs.energyImpact > rhs.energyImpact
            }
            return lhs.pid < rhs.pid

        case .memory:
            if lhs.memoryBytes != rhs.memoryBytes {
                return ascending ? lhs.memoryBytes < rhs.memoryBytes : lhs.memoryBytes > rhs.memoryBytes
            }
            return lhs.pid < rhs.pid

        case .disk:
            if lhs.totalDiskBytesPerSecond != rhs.totalDiskBytesPerSecond {
                return ascending
                    ? lhs.totalDiskBytesPerSecond < rhs.totalDiskBytesPerSecond
                    : lhs.totalDiskBytesPerSecond > rhs.totalDiskBytesPerSecond
            }
            return lhs.pid < rhs.pid

        case .network:
            if lhs.totalNetworkBytesPerSecond != rhs.totalNetworkBytesPerSecond {
                return ascending
                    ? lhs.totalNetworkBytesPerSecond < rhs.totalNetworkBytesPerSecond
                    : lhs.totalNetworkBytesPerSecond > rhs.totalNetworkBytesPerSecond
            }
            return lhs.pid < rhs.pid
        }
    }
}
