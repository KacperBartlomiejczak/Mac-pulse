import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class ProcessesViewModel {
    public private(set) var processes: [ProcessEntry] = []
    public private(set) var isMonitoring = false
    public private(set) var lastUpdated: Date?
    public var searchText = ""
    public var filterMode: ProcessFilterMode = .all
    public var sortField: ProcessSortField = .cpu
    public var sortDirection: ProcessSortDirection = .descending
    public var selectedProcessID: pid_t?
    public var expandedApplicationIDs: Set<pid_t> = []
    public var pendingTermination: ProcessTerminationRequest?
    public private(set) var statusBannerMessage: String?

    public let refreshInterval: Duration

    private let processProvider: any ProcessMonitorProvider
    private var monitoringTask: Task<Void, Never>?

    public init(
        processProvider: any ProcessMonitorProvider,
        refreshInterval: Duration = .seconds(2)
    ) {
        self.processProvider = processProvider
        self.refreshInterval = refreshInterval
    }

    public func refreshOnce() async {
        let collected = await processProvider.collectProcesses()
        processes = collected
        lastUpdated = Date()
    }

    public func startMonitoring() {
        guard monitoringTask == nil else { return }
        isMonitoring = true
        monitoringTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.refreshOnce()
                do {
                    try await Task.sleep(for: self.refreshInterval)
                } catch {
                    break
                }
            }
            self.isMonitoring = false
            self.monitoringTask = nil
        }
    }

    public func stopMonitoring() {
        monitoringTask?.cancel()
        monitoringTask = nil
        isMonitoring = false
    }

    public func toggleMonitoring() {
        if isMonitoring {
            stopMonitoring()
        } else {
            startMonitoring()
        }
    }

    public func toggleSort(for field: ProcessSortField) {
        if sortField == field {
            sortDirection = sortDirection.toggled
        } else {
            sortField = field
            sortDirection = field.defaultDirection
        }
    }

    public func requestTermination(for process: ProcessEntry, mode: ProcessTerminationMode) {
        pendingTermination = ProcessTerminationRequest(process: process, mode: mode)
    }

    public func cancelTermination() {
        pendingTermination = nil
    }

    public func confirmTermination() async {
        guard let request = pendingTermination else { return }
        pendingTermination = nil

        let succeeded = await processProvider.terminateProcess(
            pid: request.process.pid,
            mode: request.mode
        )

        if succeeded {
            statusBannerMessage = L10n.text(
                "Wysłano polecenie zakończenia dla „\(request.process.name)” (PID \(request.process.pid)).",
                en: "Sent termination request to “\(request.process.name)” (PID \(request.process.pid))."
            )
            processes.removeAll { $0.pid == request.process.pid }
            expandedApplicationIDs.remove(request.process.pid)
            if selectedProcessID == request.process.pid {
                selectedProcessID = nil
            }
        } else {
            statusBannerMessage = L10n.text(
                "Nie udało się zakończyć „\(request.process.name)” — brak uprawnień lub proces już nie działa.",
                en: "Could not terminate “\(request.process.name)” — missing permissions or process already exited."
            )
        }
    }

    public func clearStatusBanner() {
        statusBannerMessage = nil
    }

    public func revealInFinder(process: ProcessEntry) {
        guard let path = process.executablePath, !path.isEmpty else {
            statusBannerMessage = L10n.text(
                "Brak ścieżki pliku dla procesu „\(process.name)”.",
                en: "No executable path available for “\(process.name)”."
            )
            return
        }
        let url = URL(fileURLWithPath: path)
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    // MARK: - Running Applications Grouping

    public func toggleRunningApplicationsMode() {
        filterMode = (filterMode == .applications) ? .all : .applications
    }

    public func toggleApplicationExpansion(for pid: pid_t) {
        if expandedApplicationIDs.contains(pid) {
            expandedApplicationIDs.remove(pid)
        } else {
            expandedApplicationIDs.insert(pid)
        }
    }

    public func isApplicationExpanded(_ pid: pid_t) -> Bool {
        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return true
        }
        return expandedApplicationIDs.contains(pid)
    }

    public func expandAllApplications() {
        expandedApplicationIDs = Set(applicationGroups.filter(\.hasSubprocesses).map(\.id))
    }

    public func collapseAllApplications() {
        expandedApplicationIDs.removeAll()
    }

    public var hasExpandableApplications: Bool {
        applicationGroups.contains(where: \.hasSubprocesses)
    }

    public var areAllApplicationsExpanded: Bool {
        let expandableIDs = Set(applicationGroups.filter(\.hasSubprocesses).map(\.id))
        return !expandableIDs.isEmpty && expandableIDs.isSubset(of: expandedApplicationIDs)
    }

    public var applicationGroups: [ProcessApplicationGroup] {
        ProcessGroupBuilder.buildRunningApplicationGroups(
            from: processes,
            searchQuery: searchText,
            sortField: sortField,
            sortDirection: sortDirection
        )
    }

    public var displayedResultCount: Int {
        filterMode == .applications ? applicationGroups.count : filteredProcesses.count
    }

    // MARK: - Filtered & Sorted Data

    public var filteredProcesses: [ProcessEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = processes.filter { entry in
            switch filterMode {
            case .all:
                break
            case .applications:
                if !entry.isApplication { return false }
            case .heavy:
                let isHeavy = entry.cpuPercent >= 10.0
                    || entry.energyImpact >= 25.0
                    || entry.memoryBytes >= 300 * 1_048_576
                    || entry.totalDiskBytesPerSecond >= 1_048_576
                    || entry.totalNetworkBytesPerSecond >= 256 * 1024
                if !isHeavy { return false }
            }

            guard !query.isEmpty else { return true }
            if entry.name.lowercased().contains(query) { return true }
            if String(entry.pid).contains(query) { return true }
            if let path = entry.executablePath?.lowercased(), path.contains(query) { return true }
            if let bundleID = entry.bundleIdentifier?.lowercased(), bundleID.contains(query) { return true }
            return false
        }

        return filtered.sorted { lhs, rhs in
            compare(lhs, rhs)
        }
    }

    public var processCount: Int {
        processes.count
    }

    public var applicationCount: Int {
        processes.filter(\.isApplication).count
    }

    public var runningApplicationCount: Int {
        processes.filter(\.isRegularApplication).count
    }

    public var topCPUProcess: ProcessEntry? {
        processes.max { lhs, rhs in
            if lhs.cpuPercent == rhs.cpuPercent {
                return lhs.pid > rhs.pid
            }
            return lhs.cpuPercent < rhs.cpuPercent
        }
    }

    public var topMemoryProcess: ProcessEntry? {
        processes.max { lhs, rhs in
            if lhs.memoryBytes == rhs.memoryBytes {
                return lhs.pid > rhs.pid
            }
            return lhs.memoryBytes < rhs.memoryBytes
        }
    }

    public var topEnergyProcess: ProcessEntry? {
        processes.max { lhs, rhs in
            if lhs.energyImpact == rhs.energyImpact {
                return lhs.pid > rhs.pid
            }
            return lhs.energyImpact < rhs.energyImpact
        }
    }

    private func compare(_ lhs: ProcessEntry, _ rhs: ProcessEntry) -> Bool {
        let ascending = sortDirection == .ascending

        switch sortField {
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
