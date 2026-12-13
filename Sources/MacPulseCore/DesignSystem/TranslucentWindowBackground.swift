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

/// Ustawia przezroczystość okna zależnie od trybu wyglądu.
public struct WindowTransparencyConfigurator: NSViewRepresentable {
    private let isTranslucent: Bool

    public init(isTranslucent: Bool) {
        self.isTranslucent = isTranslucent
    }

    public func makeNSView(context: Context) -> NSView {
        NSView()
    }

    public func updateNSView(_ view: NSView, context: Context) {
        let translucent = isTranslucent
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.isOpaque = !translucent
            window.backgroundColor = translucent ? .clear : .windowBackgroundColor
            window.titlebarAppearsTransparent = true
        }
    }
}
