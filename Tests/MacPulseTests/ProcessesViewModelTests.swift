import Foundation
import Testing
@testable import MacPulseCore

private actor MockProcessMonitorProvider: ProcessMonitorProvider {
    private var entries: [ProcessEntry]
    private var terminateShouldSucceed: Bool
    private(set) var terminatedCalls: [(pid: pid_t, mode: ProcessTerminationMode)] = []

    init(entries: [ProcessEntry], terminateShouldSucceed: Bool = true) {
        self.entries = entries
        self.terminateShouldSucceed = terminateShouldSucceed
    }

    func collectProcesses() async -> [ProcessEntry] {
        entries
    }

    func terminateProcess(pid: pid_t, mode: ProcessTerminationMode) async -> Bool {
        terminatedCalls.append((pid, mode))
        return terminateShouldSucceed
    }
}

@Suite("ProcessesViewModel")
@MainActor
struct ProcessesViewModelTests {
    private static let sampleProcesses: [ProcessEntry] = [
        ProcessEntry(
            pid: 101,
            name: "Xcode",
            bundleIdentifier: "com.apple.dt.Xcode",
            executablePath: "/Applications/Xcode.app",
            isApplication: true,
            cpuPercent: 64.5,
            memoryBytes: 2_500 * 1_048_576,
            diskReadBytesPerSecond: 12_000_000,
            diskWriteBytesPerSecond: 4_000_000,
            networkDownloadBytesPerSecond: 50_000,
            networkUploadBytesPerSecond: 10_000
        ),
        ProcessEntry(
            pid: 202,
            name: "Safari",
            bundleIdentifier: "com.apple.Safari",
            executablePath: "/Applications/Safari.app",
            isApplication: true,
            cpuPercent: 8.2,
            memoryBytes: 600 * 1_048_576,
            diskReadBytesPerSecond: 500_000,
            diskWriteBytesPerSecond: 100_000,
            networkDownloadBytesPerSecond: 2_500_000,
            networkUploadBytesPerSecond: 300_000
        ),
        ProcessEntry(
            pid: 303,
            name: "mds_stores",
            executablePath: "/System/Library/Frameworks/CoreServices.framework/mds_stores",
            isApplication: false,
            cpuPercent: 1.5,
            memoryBytes: 45 * 1_048_576,
            diskReadBytesPerSecond: 0,
            diskWriteBytesPerSecond: 0,
            networkDownloadBytesPerSecond: 0,
            networkUploadBytesPerSecond: 0
        )
    ]

    @Test("Collects processes and computes summary metrics")
    func collectsAndComputesSummary() async {
        let provider = MockProcessMonitorProvider(entries: Self.sampleProcesses)
        let viewModel = ProcessesViewModel(processProvider: provider)

        await viewModel.refreshOnce()

        #expect(viewModel.processCount == 3)
        #expect(viewModel.applicationCount == 2)
        #expect(viewModel.topCPUProcess?.pid == 101)
        #expect(viewModel.topMemoryProcess?.pid == 101)
        #expect(viewModel.lastUpdated != nil)
    }

    @Test("Filters by mode and search query")
    func filtersByModeAndSearch() async {
        let provider = MockProcessMonitorProvider(entries: Self.sampleProcesses)
        let viewModel = ProcessesViewModel(processProvider: provider)
        await viewModel.refreshOnce()

        viewModel.filterMode = .applications
        #expect(viewModel.filteredProcesses.map(\.pid) == [101, 202])

        viewModel.filterMode = .heavy
        #expect(viewModel.filteredProcesses.map(\.pid) == [101, 202])

        viewModel.filterMode = .all
        viewModel.searchText = "303"
        #expect(viewModel.filteredProcesses.map(\.pid) == [303])

        viewModel.searchText = "safari"
        #expect(viewModel.filteredProcesses.map(\.pid) == [202])
    }

    @Test("Sorts by each column and toggles sort direction")
    func sortsAndTogglesDirection() async {
        let provider = MockProcessMonitorProvider(entries: Self.sampleProcesses)
        let viewModel = ProcessesViewModel(processProvider: provider)
        await viewModel.refreshOnce()

        // Default is CPU descending
        #expect(viewModel.filteredProcesses.map(\.pid) == [101, 202, 303])

        // Toggle CPU -> ascending
        viewModel.toggleSort(for: .cpu)
        #expect(viewModel.sortDirection == .ascending)
        #expect(viewModel.filteredProcesses.map(\.pid) == [303, 202, 101])

        // Sort by network -> descending by default
        viewModel.toggleSort(for: .network)
        #expect(viewModel.sortField == .network)
        #expect(viewModel.sortDirection == .descending)
        #expect(viewModel.filteredProcesses.map(\.pid) == [202, 101, 303])

        // Sort by name -> ascending by default
        viewModel.toggleSort(for: .name)
        #expect(viewModel.sortField == .name)
        #expect(viewModel.sortDirection == .ascending)
        #expect(viewModel.filteredProcesses.map(\.name) == ["mds_stores", "Safari", "Xcode"])
    }

    @Test("Handles termination confirmation and updates list on success")
    func handlesTerminationSuccess() async {
        let provider = MockProcessMonitorProvider(entries: Self.sampleProcesses, terminateShouldSucceed: true)
        let viewModel = ProcessesViewModel(processProvider: provider)
        await viewModel.refreshOnce()

        let safari = Self.sampleProcesses[1]
        viewModel.selectedProcessID = safari.id
        viewModel.requestTermination(for: safari, mode: .graceful)
        #expect(viewModel.pendingTermination?.process.pid == safari.pid)

        await viewModel.confirmTermination()

        #expect(viewModel.pendingTermination == nil)
        #expect(viewModel.processes.contains(where: { $0.pid == safari.pid }) == false)
        #expect(viewModel.selectedProcessID == nil)
        #expect(viewModel.statusBannerMessage != nil)
        let calls = await provider.terminatedCalls
        #expect(calls.count == 1)
        #expect(calls.first?.pid == safari.pid)
        #expect(calls.first?.mode == .graceful)
    }

    @Test("Keeps process in list and reports error when termination fails")
    func handlesTerminationFailure() async {
        let provider = MockProcessMonitorProvider(entries: Self.sampleProcesses, terminateShouldSucceed: false)
        let viewModel = ProcessesViewModel(processProvider: provider)
        await viewModel.refreshOnce()

        let target = Self.sampleProcesses[2]
        viewModel.requestTermination(for: target, mode: .force)
        await viewModel.confirmTermination()

        #expect(viewModel.processes.contains(where: { $0.pid == target.pid }) == true)
        let message = viewModel.statusBannerMessage ?? ""
        #expect(message.contains("Nie udało się") || message.contains("Could not terminate"))
    }

    @Test("Toggles running applications mode and manages expandable subprocess groups")
    func togglesRunningAppsAndExpansion() async throws {
        let entries = [
            ProcessEntry(
                pid: 101,
                parentPID: 1,
                name: "Xcode",
                bundleIdentifier: "com.apple.dt.Xcode",
                executablePath: "/Applications/Xcode.app",
                isApplication: true,
                isRegularApplication: true,
                cpuPercent: 20.0,
                memoryBytes: 1_000 * 1_048_576
            ),
            ProcessEntry(
                pid: 102,
                parentPID: 101,
                name: "swift-frontend",
                executablePath: "/Applications/Xcode.app/Contents/Developer/Toolchains/swift-frontend",
                isApplication: false,
                isRegularApplication: false,
                cpuPercent: 55.0,
                memoryBytes: 800 * 1_048_576
            ),
            ProcessEntry(
                pid: 201,
                parentPID: 1,
                name: "BackgroundAgent",
                executablePath: "/System/Library/CoreServices/BackgroundAgent.app",
                isApplication: true,
                isRegularApplication: false,
                cpuPercent: 0.5,
                memoryBytes: 20 * 1_048_576
            )
        ]

        let provider = MockProcessMonitorProvider(entries: entries)
        let viewModel = ProcessesViewModel(processProvider: provider)
        await viewModel.refreshOnce()

        #expect(viewModel.runningApplicationCount == 1)
        #expect(viewModel.filterMode == .all)

        viewModel.toggleRunningApplicationsMode()
        #expect(viewModel.filterMode == .applications)
        #expect(viewModel.displayedResultCount == 1)
        #expect(viewModel.hasExpandableApplications == true)

        let xcodeGroup = try #require(viewModel.applicationGroups.first)
        #expect(xcodeGroup.mainProcess.pid == 101)
        #expect(xcodeGroup.subprocesses.map(\.pid) == [102])
        #expect(viewModel.isApplicationExpanded(101) == false)

        viewModel.toggleApplicationExpansion(for: 101)
        #expect(viewModel.isApplicationExpanded(101) == true)
        #expect(viewModel.areAllApplicationsExpanded == true)

        viewModel.collapseAllApplications()
        #expect(viewModel.isApplicationExpanded(101) == false)

        // Search auto-expands matching groups
        viewModel.searchText = "swift-frontend"
        #expect(viewModel.isApplicationExpanded(101) == true)
        viewModel.searchText = ""

        viewModel.toggleRunningApplicationsMode()
        #expect(viewModel.filterMode == .all)
    }
}
