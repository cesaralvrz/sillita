import AppKit
import QuickLookUI
import SillitaCore
import SwiftUI

/// Main window. Created once and reused.
@MainActor
final class SillitaWindowController: NSObject, NSWindowDelegate {
    private let state: AppState
    private let window: SillitaWindow
    private var keyMonitor: Any?

    init(state: AppState) {
        self.state = state
        window = SillitaWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 540),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: true)
        super.init()

        trackChanges({ [settings = state.settings] in settings.resolvedLanguage }) { [weak self] in
            self?.window.title = $0.text("The Chair", "La Silla")
        }
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenNone]
        // The palette is a fixed warm light one, also when the system is in dark mode.
        window.appearance = NSAppearance(named: .aqua)
        window.backgroundColor = NSColor(SillitaTheme.background)
        window.contentMinSize = NSSize(width: 420, height: 500)
        window.contentMaxSize = NSSize(width: 640, height: 680)
        window.quickLook = state.quickLook
        window.delegate = self

        let content = FileDropHostView(state: state, content: SillitaMainView())
        content.onTargetedChange = { [weak state] in state?.isWindowDropTargeted = $0 }
        content.frame = NSRect(x: 0, y: 0, width: 440, height: 540)
        window.contentView = content

        state.quickLook.onArrowKey = { [weak state] in state?.moveFileSelection(by: $0) }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window === self.window, self.handleKey(event) else { return event }
            return nil
        }
    }

    /// Brings the window forward. If it was closed, places it next to `chair`.
    func show(near chair: NSRect?) {
        if window.isMiniaturized {
            window.deminiaturize(nil)
        } else if !window.isVisible {
            place(near: chair)
        }
        state.isWindowVisible = true
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func place(near chair: NSRect?) {
        guard let chair,
              let area = NSScreen.screens.first(where: { $0.frame.intersects(chair) })?.visibleFrame
        else {
            window.center()
            return
        }
        let gap: CGFloat = 16
        var frame = window.frame
        frame.origin.x = chair.minX - gap - frame.width
        if frame.minX < area.minX { frame.origin.x = chair.maxX + gap }
        frame.origin.y = chair.midY - frame.height / 2
        window.setFrame(frame.clamped(to: area.insetBy(dx: 8, dy: 8)), display: false)
    }

    // MARK: - NSWindowDelegate

    func windowDidBecomeKey(_ notification: Notification) { state.refresh() }

    func windowWillClose(_ notification: Notification) {
        state.isWindowVisible = false
        state.quickLook.close()
    }

    func windowDidMiniaturize(_ notification: Notification) { state.isWindowVisible = false }
    func windowDidDeminiaturize(_ notification: Notification) { state.isWindowVisible = true }

    // MARK: - File list shortcuts

    /// - Returns: Whether the key was used.
    private func handleKey(_ event: NSEvent) -> Bool {
        guard state.activeTab == .files, window.attachedSheet == nil,
              !(window.firstResponder is NSText) else { return false }
        let command = event.modifierFlags.intersection([.command, .option, .control, .shift]) == .command
        let selection = state.selectedFiles
        switch event.keyCode {
        case 49 where !selection.isEmpty:  // Space
            state.quickLook.toggle(selection.map(\.url))
        case 125 where !command: state.moveFileSelection(by: 1)  // Down
        case 126 where !command: state.moveFileSelection(by: -1)  // Up
        case 51 where command && !selection.isEmpty: state.trash(selection)  // ⌘⌫
        case 53 where !selection.isEmpty: state.fileList.selection = []  // Esc
        default:
            guard command, event.charactersIgnoringModifiers == "a" else { return false }
            state.fileList.selection = Set(state.visibleFiles.map(\.id))
        }
        return true
    }
}

/// Window that lets the shared Quick Look panel find our coordinator.
final class SillitaWindow: NSWindow {
    weak var quickLook: QuickLookCoordinator?

    nonisolated override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool { true }

    nonisolated override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) {
        MainActor.assumeIsolated { quickLook?.attach() }
    }

    nonisolated override func endPreviewPanelControl(_ panel: QLPreviewPanel!) {
        MainActor.assumeIsolated { quickLook?.detach() }
    }
}
