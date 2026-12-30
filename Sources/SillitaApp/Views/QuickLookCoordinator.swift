import AppKit
import QuickLookUI

/// Feeds the system Quick Look panel with the selected files.
@MainActor
final class QuickLookCoordinator: NSObject, @preconcurrency QLPreviewPanelDataSource, @preconcurrency QLPreviewPanelDelegate {
    private var urls: [URL] = []
    /// Up (-1) or down (+1) pressed while the panel has the keyboard.
    var onArrowKey: (Int) -> Void = { _ in }

    private var visiblePanel: QLPreviewPanel? {
        guard QLPreviewPanel.sharedPreviewPanelExists(), let panel = QLPreviewPanel.shared(), panel.isVisible
        else { return nil }
        return panel
    }

    func toggle(_ urls: [URL]) {
        if visiblePanel != nil { close() } else { show(urls) }
    }

    func show(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        self.urls = urls
        if let panel = visiblePanel {
            panel.reloadData()
        } else {
            QLPreviewPanel.shared()?.makeKeyAndOrderFront(nil)
        }
    }

    /// Follows the selection while the panel is open.
    func update(_ urls: [URL]) {
        guard let panel = visiblePanel, urls != self.urls else { return }
        guard !urls.isEmpty else { return close() }
        self.urls = urls
        panel.reloadData()
    }

    func close() { visiblePanel?.orderOut(nil) }

    // MARK: - Panel control

    func attach() {
        QLPreviewPanel.shared()?.dataSource = self
        QLPreviewPanel.shared()?.delegate = self
    }

    func detach() {
        QLPreviewPanel.shared()?.dataSource = nil
        QLPreviewPanel.shared()?.delegate = nil
    }

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { urls.count }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! {
        urls.indices.contains(index) ? urls[index] as NSURL : nil
    }

    func previewPanel(_ panel: QLPreviewPanel!, handle event: NSEvent!) -> Bool {
        guard event.type == .keyDown, event.keyCode == 125 || event.keyCode == 126 else { return false }
        onArrowKey(event.keyCode == 125 ? 1 : -1)
        return true
    }
}
