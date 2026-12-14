import Foundation
import Testing
@testable import MacPulseCore

@MainActor
struct StartupManagerViewModelTests {
    private actor MockStartupProvider: StartupManagerProvider {
        var items: [StartupItem]
        var shouldFailToggle = false
        var shouldFailTrash = false
        var toggledHistory: [(id: String, enabled: Bool)] = []
        var trashedIDs: [String] = []

        init(items: [StartupItem]) {
            self.items = items
        }

        func scanItems() async -> StartupScanSummary {
            StartupScanSummary(items: items)
        }

        func setEnabled(_ enabled: Bool, item: StartupItem) async throws {
            if shouldFailToggle {
                throw StartupManagerError.commandFailed("mock failure")
            }
            toggledHistory.append((item.id, enabled))
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                let current = items[index]
                items[index] = StartupItem(
                    id: current.id,
                    label: current.label,
                    displayName: current.displayName,
                    vendorName: current.vendorName,
                    category: current.category,
                    status: enabled ? .enabled : .disabled,
                    isEnabled: enabled,
                    programPath: current.programPath,
                    plistURL: current.plistURL,
                    runAtLoad: current.runAtLoad
                )
            }
        }

        func moveToTrash(item: StartupItem) async throws {
            if shouldFailTrash {
                throw StartupManagerError.trashFailed("permission denied")
            }
            trashedIDs.append(item.id)
            items.removeAll { $0.id == item.id }
        }
    }

    private func sampleItems() -> [StartupItem] {
        [
            StartupItem(
                id: "user-1",
                label: "homebrew.mxcl.postgresql",
                displayName: "PostgreSQL",
                vendorName: "Homebrew",
                category: .userLaunchAgent,
                status: .running(pid: 881),
                isEnabled: true,
                programPath: "/opt/homebrew/bin/postgres",
                plistURL: URL(fileURLWithPath: "/Users/test/Library/LaunchAgents/homebrew.mxcl.postgresql.plist"),
                runAtLoad: true
            ),
            StartupItem(
                id: "sys-1",
                label: "com.google.keystone.agent",
                displayName: "Google Keystone Agent",
                vendorName: "Google",
                category: .systemLaunchAgent,
                status: .enabled,
                isEnabled: true,
                plistURL: URL(fileURLWithPath: "/Library/LaunchAgents/com.google.keystone.agent.plist")
            ),
            StartupItem(
                id: "login-1",
                label: "com.raycast.macos",
                displayName: "Raycast",
                vendorName: "Raycast",
                category: .loginItem,
                status: .disabled,
                isEnabled: false
            )
        ]
    }

    @Test("Wczytuje elementy i poprawnie oblicza liczniki KPI")
    func loadsItemsAndComputesMetrics() async {
        let provider = MockStartupProvider(items: sampleItems())
        let viewModel = StartupManagerViewModel(provider: provider)

        await viewModel.loadIfNeeded()

        #expect(viewModel.hasLoaded == true)
        #expect(viewModel.totalCount == 3)
        #expect(viewModel.enabledCount == 2)
        #expect(viewModel.runningCount == 1)
        #expect(viewModel.manageableCount == 1)
        #expect(viewModel.itemCount(for: .userLaunchAgent) == 1)
        #expect(viewModel.itemCount(for: .systemLaunchAgent) == 1)
        #expect(viewModel.itemCount(for: .loginItem) == 1)
    }

    @Test("Filtruje elementy po kategorii, wyszukiwaniu i statusie włączenia")
    func filtersItemsByCategorySearchAndEnabled() async {
        let provider = MockStartupProvider(items: sampleItems())
        let viewModel = StartupManagerViewModel(provider: provider)
        await viewModel.refresh()

        viewModel.selectedCategoryFilter = .userLaunchAgent
        #expect(viewModel.filteredItems.map(\.id) == ["user-1"])

        viewModel.selectedCategoryFilter = nil
        viewModel.showOnlyEnabled = true
        #expect(viewModel.filteredItems.count == 2)

        viewModel.searchText = "keystone"
        #expect(viewModel.filteredItems.map(\.id) == ["sys-1"])
    }

    @Test("Przełącza agenta użytkownika i blokuje przełączanie elementów systemowych")
    func togglesUserAgentAndProtectsSystemItems() async throws {
        let provider = MockStartupProvider(items: sampleItems())
        let viewModel = StartupManagerViewModel(provider: provider)
        await viewModel.refresh()

        let userItem = try #require(viewModel.items.first(where: { $0.id == "user-1" }))
        await viewModel.setEnabled(false, for: userItem)

        let updated = try #require(viewModel.items.first(where: { $0.id == "user-1" }))
        #expect(updated.isEnabled == false)
        #expect(updated.status == .disabled)
        #expect(viewModel.statusBannerMessage != nil)

        let systemItem = try #require(viewModel.items.first(where: { $0.id == "sys-1" }))
        await viewModel.setEnabled(false, for: systemItem)
        let toggledHistory = await provider.toggledHistory
        #expect(toggledHistory.count == 1)
    }

    @Test("Potwierdzenie przeniesienia do Kosza usuwa agenta z listy")
    func moveToTrashRemovesUserAgentAfterConfirmation() async throws {
        let provider = MockStartupProvider(items: sampleItems())
        let viewModel = StartupManagerViewModel(provider: provider)
        await viewModel.refresh()

        let userItem = try #require(viewModel.items.first(where: { $0.id == "user-1" }))
        viewModel.requestMoveToTrash(userItem)
        #expect(viewModel.itemPendingTrash?.id == "user-1")

        await viewModel.confirmMoveToTrash()
        #expect(viewModel.itemPendingTrash == nil)
        #expect(viewModel.items.contains(where: { $0.id == "user-1" }) == false)
        let trashedIDs = await provider.trashedIDs
        #expect(trashedIDs == ["user-1"])
    }
}
