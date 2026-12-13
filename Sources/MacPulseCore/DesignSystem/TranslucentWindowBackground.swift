import AppKit
import SwiftUI

/// Tło okna z efektem „vibrancy" (widać pulpit i okna pod spodem) oraz
/// konfiguracja `NSWindow` pod przezroczystość.
public struct TranslucentWindowBackground: NSViewRepresentable {
    public init() {}

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .underWindowBackground
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
        return view
    }

    public func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

/// Ustawia przezroczystość oraz wygląd `NSWindow` zależnie od trybu wyglądu.
public struct WindowTransparencyConfigurator: NSViewRepresentable {
    private let mode: AppearanceMode

    public init(mode: AppearanceMode) {
        self.mode = mode
    }

    public func makeNSView(context: Context) -> NSView {
        NSView()
    }

    public func updateNSView(_ view: NSView, context: Context) {
        let currentMode = mode
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.isOpaque = !currentMode.isTranslucent
            window.backgroundColor = currentMode.isTranslucent ? .clear : .windowBackgroundColor
            window.titlebarAppearsTransparent = true
            switch currentMode {
            case .gaming:
                window.appearance = NSAppearance(named: .darkAqua)
            case .translucent:
                window.appearance = nil
            case .light:
                window.appearance = NSAppearance(named: .aqua)
            }
        }
    }
}
