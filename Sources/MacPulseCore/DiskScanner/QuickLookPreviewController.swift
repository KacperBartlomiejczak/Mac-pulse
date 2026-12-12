import AppKit
import Foundation
import QuickLookUI

@MainActor
public final class QuickLookPreviewController: NSObject, QLPreviewPanelDataSource {
    public static let shared = QuickLookPreviewController()

    private var previewURL: URL?

    private override init() {
        super.init()
    }

    public func preview(url: URL) {
        previewURL = url
        guard let panel = QLPreviewPanel.shared() else { return }
        NSApp.activate()
        panel.dataSource = self
        panel.reloadData()
        panel.makeKeyAndOrderFront(nil)
    }

    public nonisolated func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int {
        MainActor.assumeIsolated {
            previewURL != nil ? 1 : 0
        }
    }

    public nonisolated func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! {
        MainActor.assumeIsolated {
            previewURL as NSURL?
        }
    }
}
