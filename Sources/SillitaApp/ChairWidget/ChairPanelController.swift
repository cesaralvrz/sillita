import AppKit
import SillitaCore
import SwiftUI

/// Owns the transparent panel that shows the chair on the desktop.
@MainActor
final class ChairPanelController: NSObject {
    private let state: AppState
    private let panel: ChairPanel
    private let view: ChairPanelView

    init(state: AppState) {
        self.state = state
        view = ChairPanelView(state: state)
        panel = ChairPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false)
        super.init()

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.contentView = view

        view.onClick = { [weak state] in state?.open(.overview) }
        view.onDrag = { [weak self] in self?.moveChair(to: $0) }
        view.onDragEnd = { [weak self] in self?.savePosition() }

        let settings = state.settings
        trackChanges({ settings.resolvedLanguage }) { [weak self] in
            self?.panel.title = $0.text("Chair", "Silla")
        }
        trackChanges({ settings.chairSize }) { [weak self] in self?.resize(to: $0.dimension) }
        trackChanges({ settings.chairPositionX == nil || settings.chairPositionY == nil }) { [weak self] isDefault in
            if isDefault { self?.placeAtDefaultPosition() }
        }
        trackChanges({ settings.windowLevel }) { [weak self] in self?.apply(level: $0) }
        trackChanges({ [weak state] in state?.isChairVisible ?? false }) { [weak self] visible in
            if visible { self?.panel.orderFrontRegardless() } else { self?.panel.orderOut(nil) }
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    /// Screen frame of the chair itself, or `nil` while hidden.
    var visibleChairFrame: NSRect? { panel.isVisible ? chairFrame : nil }

    // MARK: - Geometry
    // Positions always refer to the chair's own square, not to the larger panel.

    private var chairFrame: NSRect {
        let dimension = state.settings.chairSize.dimension
        return NSRect(
            x: panel.frame.minX + ChairMetrics.side, y: panel.frame.minY + ChairMetrics.bottom,
            width: dimension, height: dimension)
    }

    /// Moves the chair, keeping it inside the screen nearest to `origin`.
    private func moveChair(to origin: NSPoint) {
        let dimension = state.settings.chairSize.dimension
        let target = NSRect(x: origin.x, y: origin.y, width: dimension, height: dimension)
        guard let area = Self.screen(nearest: NSPoint(x: target.midX, y: target.midY))?.visibleFrame else { return }
        let clamped = target.clamped(to: area)
        panel.setFrame(
            NSRect(
                origin: NSPoint(x: clamped.minX - ChairMetrics.side, y: clamped.minY - ChairMetrics.bottom),
                size: ChairMetrics.panelSize(for: dimension)),
            display: true)
    }

    private func resize(to dimension: CGFloat) {
        if let x = state.settings.chairPositionX, let y = state.settings.chairPositionY {
            // On later changes, keep the feet of the chair where they are.
            let previous = panel.frame.width - ChairMetrics.side * 2
            let shift = previous > 0 ? (previous - dimension) / 2 : 0
            moveChair(to: NSPoint(x: x + shift, y: y))
            if shift != 0 { savePosition() }
        } else {
            placeAtDefaultPosition()
        }
    }

    private func placeAtDefaultPosition() {
        // `screens.first` is the one with the menu bar.
        guard let area = NSScreen.screens.first?.visibleFrame else { return }
        let dimension = state.settings.chairSize.dimension
        moveChair(to: NSPoint(x: area.maxX - dimension - 36, y: area.minY + 28))
    }

    private func savePosition() {
        state.settings.chairPositionX = chairFrame.minX
        state.settings.chairPositionY = chairFrame.minY
    }

    @objc private func screensChanged() {
        // Not saved: the chair returns to its place when the display is connected again.
        if let x = state.settings.chairPositionX, let y = state.settings.chairPositionY {
            moveChair(to: NSPoint(x: x, y: y))
        } else {
            placeAtDefaultPosition()
        }
    }

    private static func screen(nearest point: NSPoint) -> NSScreen? {
        NSScreen.screens.min { $0.frame.squaredDistance(to: point) < $1.frame.squaredDistance(to: point) }
    }

    private func apply(level: WindowLevelPreference) {
        switch level {
        case .desktop:
            panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        case .floating:
            panel.level = .floating
        }
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    }
}

extension NSRect {
    func clamped(to area: NSRect) -> NSRect {
        var result = self
        result.origin.x = max(area.minX, min(minX, area.maxX - width))
        result.origin.y = max(area.minY, min(minY, area.maxY - height))
        return result
    }

    func squaredDistance(to point: NSPoint) -> CGFloat {
        let dx = max(minX - point.x, 0, point.x - maxX)
        let dy = max(minY - point.y, 0, point.y - maxY)
        return dx * dx + dy * dy
    }
}

private final class ChairPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    /// The transparent margin may leave the screen; the controller clamps the chair itself.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// Handles clicks, repositioning, the context menu and drops for the chair.
private final class ChairPanelView: FileDropHostView {
    var onClick: () -> Void = {}
    /// Receives the new screen origin of the chair.
    var onDrag: (NSPoint) -> Void = { _ in }
    var onDragEnd: () -> Void = {}

    private weak var state: AppState?
    private var dragStart: (mouse: NSPoint, chair: NSPoint)?
    private var isDragging = false

    init(state: AppState) {
        self.state = state
        let interaction = ChairInteraction()
        super.init(state: state, content: ChairWidgetView(interaction: interaction))
        onTargetedChange = { interaction.isDropTargeted = $0 }
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    override func accessibilityLabel() -> String? { state?.text("Sillita chair", "Silla de Sillita") }
    override func accessibilityValue() -> Any? { state.map { fileCount($0.storage.items.count, $0.language) } }
    override func accessibilityPerformPress() -> Bool { onClick(); return true }

    private var chairRect: NSRect {
        NSRect(
            x: ChairMetrics.side, y: ChairMetrics.bottom,
            width: bounds.width - ChairMetrics.side * 2,
            height: bounds.height - ChairMetrics.top - ChairMetrics.bottom)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        chairRect.contains(convert(point, from: superview)) ? self : nil
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) {
            if let menu = menu(for: event) { NSMenu.popUpContextMenu(menu, with: event, for: self) }
            return
        }
        guard let window else { return }
        let chair = window.convertPoint(toScreen: chairRect.origin)
        dragStart = (NSEvent.mouseLocation, chair)
        isDragging = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let dragStart else { return }
        let mouse = NSEvent.mouseLocation
        let dx = mouse.x - dragStart.mouse.x
        let dy = mouse.y - dragStart.mouse.y
        if !isDragging, hypot(dx, dy) < 4 { return }
        isDragging = true
        onDrag(NSPoint(x: dragStart.chair.x + dx, y: dragStart.chair.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        guard dragStart != nil else { return }
        dragStart = nil
        if isDragging { onDragEnd() } else { onClick() }
        isDragging = false
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        guard let state else { return nil }
        let menu = NSMenu()
        SillitaMenu.fill(menu, state: state)
        return menu
    }
}
