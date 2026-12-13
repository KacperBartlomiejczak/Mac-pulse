import SwiftUI

/// Przechowuje akcję `openWindow`, aby można było ponownie otworzyć okno główne
/// (np. z ikony w Menu Bar) po jego zamknięciu, gdy aplikacja działa w tle.
@MainActor
final class MainWindowOpener {
    private var action: (() -> Void)?

    func register(_ openWindow: OpenWindowAction) {
        action = { openWindow(id: MainWindowOpener.windowID) }
    }

    func open() {
        action?()
    }

    static let windowID = "main"
}

/// Niewidoczny widok przechwytujący `openWindow` z środowiska sceny.
struct MainWindowOpenerRegistrar: View {
    let opener: MainWindowOpener
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .onAppear { opener.register(openWindow) }
    }
}
