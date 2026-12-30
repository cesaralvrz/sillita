import AppKit
import Observation
import os
import ServiceManagement
import SillitaAI
import SillitaCore

enum MainTab: Sendable {
    case overview, files, organize, settings
}

/// What the "Undo" button of the current toast does.
enum ToastUndo {
    case organization
    /// Puts items that were just collected back where they came from.
    case restore([SillitaItem])
}

/// Single source of truth shared by the chair, the menu bar and the main window.
@MainActor
@Observable
final class AppState {
    let settings: SillitaSettings
    let storage: ChairStorageManager
    let watcher: DesktopWatcher
    let claudeOrganizer = ClaudeOrganizer()
    let fileList = FileListModel()
    @ObservationIgnored let quickLook = QuickLookCoordinator()

    var isChairVisible = true {
        didSet {
            // Never leave the user without a way back to the app.
            if !isChairVisible, !settings.showMenuBarIcon { settings.showMenuBarIcon = true }
        }
    }
    var activeTab: MainTab = .overview
    var isWindowVisible = false
    /// Files are being dragged over the main window.
    var isWindowDropTargeted = false
    /// Incremented each time something lands on the chair, to trigger its bounce.
    private(set) var dropPulse = 0

    private(set) var lastOrganizationResult: OrganizationResult?
    private(set) var toastMessage: String?
    private(set) var toastUndo: ToastUndo?
    /// Automatic capture is on, but the Desktop could not be opened.
    private(set) var isCaptureBlocked = false
    /// `nil` until the first check finishes.
    private(set) var claudeAvailability: ClaudeAvailability?

    /// Shows the main window. Set by the app delegate.
    @ObservationIgnored var presentWindow: () -> Void = {}
    @ObservationIgnored private var toastTask: Task<Void, Never>?
    /// Names dragged out of the list, so a drop on the Desktop is not captured again.
    @ObservationIgnored private var draggedOut: [String: Date] = [:]
    @ObservationIgnored private let logger = Logger(subsystem: "Sillita", category: "App")

    init(
        settings: SillitaSettings = SillitaSettings(),
        storage: ChairStorageManager = ChairStorageManager()
    ) {
        self.settings = settings
        self.storage = storage
        watcher = DesktopWatcher(desktopURL: storage.desktopDirectory) { _ in }
        watcher.onNewFiles = { [weak self] in self?.capture($0) }
    }

    /// Begins reacting to preference changes. Call once, after the UI exists.
    func start() {
        trackChanges({ [settings] in settings.captureMode }) { [weak self] _ in self?.syncWatcher() }
        trackChanges({ [settings] in settings.launchAtLogin }) { [weak self] in self?.syncLoginItem(enabled: $0) }
        trackChanges({ [settings] in settings.showMenuBarIcon }) { [weak self] shown in
            guard let self, !shown, !self.isChairVisible else { return }
            self.isChairVisible = true
        }
    }

    // MARK: - Language

    /// Language of the interface. Views that read it update when the user changes it.
    var language: ResolvedLanguage { settings.resolvedLanguage }

    /// Picks the text for the current language.
    func text(_ english: String, _ spanish: String) -> String { language.text(english, spanish) }

    // MARK: - Navigation

    func open(_ tab: MainTab) {
        activeTab = tab
        presentWindow()
    }

    /// Catches up with changes made outside the app (files moved in Finder, permissions…).
    func refresh() {
        syncWatcher()
        if storage.items.contains(where: { !FileManager.default.fileExists(atPath: $0.url.path) }) {
            storage.loadItems()
        }
    }

    // MARK: - Collecting

    /// - Parameters:
    ///   - moveFiles: `false` when the drag source only allows copying.
    ///   - canUndo: Whether the files have an original place worth going back to.
    func addFiles(_ urls: [URL], moveFiles: Bool = true, canUndo: Bool = true) {
        guard !urls.isEmpty else { return }
        let added = storage.addItems(from: urls, moveFiles: moveFiles)
        guard !added.isEmpty else {
            showToast(text("Couldn't put it on the chair", "No se pudo poner en la silla"))
            return
        }
        celebrate()
        let message = added.count == urls.count
            ? (added.count == 1
                ? text("1 file added", "1 archivo añadido")
                : text("\(added.count) files added", "\(added.count) archivos añadidos"))
            : text(
                "Only \(added.count) of \(urls.count) could be added",
                "Solo se pudieron añadir \(added.count) de \(urls.count)")
        showToast(message, undo: moveFiles && canUndo ? .restore(added) : nil)
    }

    func sweepDesktop() {
        do {
            _ = try FileManager.default.contentsOfDirectory(atPath: storage.desktopDirectory.path)
        } catch {
            showToast(text(
                "Sillita isn't allowed to read the Desktop", "Sillita no tiene permiso para leer el Escritorio"))
            return
        }
        let added = storage.sweepDesktop()
        guard !added.isEmpty else {
            showToast(text("There's nothing to collect on the Desktop", "No hay nada que recoger en el Escritorio"))
            return
        }
        celebrate()
        let files = fileCount(added.count, language)
        showToast(text(
            "\(files) from the Desktop to the chair", "\(files) del Escritorio a la silla"), undo: .restore(added))
    }

    private func capture(_ urls: [URL]) {
        draggedOut = draggedOut.filter { $0.value.timeIntervalSinceNow > -15 }
        let new = urls.filter { draggedOut.removeValue(forKey: $0.lastPathComponent) == nil }
        if !storage.addItems(from: new).isEmpty { celebrate() }
    }

    private func celebrate() {
        dropPulse += 1
        if settings.soundEffectsEnabled { NSSound(named: "Pop")?.play() }
    }

    // MARK: - Items

    func restore(_ items: [SillitaItem]) {
        do {
            // Restored files may land on the Desktop: tell the watcher, even after a failure.
            defer { watcher.acknowledgeCurrentContents() }
            try storage.restoreToDesktop(items, language: language)
            showToast(items.count == 1
                ? text("File put back in its place", "Archivo devuelto a su sitio")
                : text(
                    "\(items.count) files put back in their place", "\(items.count) archivos devueltos a su sitio"))
        } catch {
            showToast(error.localizedDescription(for: language))
        }
    }

    func trash(_ items: [SillitaItem]) {
        do {
            try storage.moveToTrash(items, language: language)
            let files = fileCount(items.count, language)
            showToast(text("\(files) moved to the Trash", "\(files) en la papelera"))
        } catch {
            showToast(error.localizedDescription(for: language))
        }
    }

    func openFile(_ item: SillitaItem) {
        if !NSWorkspace.shared.open(item.url) {
            showToast(text("Couldn't open “\(item.name)”", "No se pudo abrir «\(item.name)»"))
        }
    }

    func revealInFinder(_ items: [SillitaItem]) {
        NSWorkspace.shared.activateFileViewerSelecting(items.map(\.url))
    }

    func openChairFolder() {
        NSWorkspace.shared.open(storage.storageDirectory)
    }

    /// Call when a row starts being dragged out of the window.
    func beganDraggingOut(_ item: SillitaItem) {
        draggedOut[item.name] = .now
        Task { [weak self] in
            while NSEvent.pressedMouseButtons & 1 != 0 {
                try? await Task.sleep(for: .milliseconds(200))
            }
            self?.draggedOut[item.name] = .now
            // Give the receiving app time to move the file before looking for it.
            try? await Task.sleep(for: .seconds(1))
            self?.refresh()
        }
    }

    // MARK: - Organizing

    /// - Returns: Whether anything was moved.
    @discardableResult
    func organize(_ plan: OrganizationPlan) -> Bool {
        do {
            // The destination may be the Desktop itself.
            defer { watcher.acknowledgeCurrentContents() }
            let result = try storage.executeOrganizationPlan(plan, language: language)
            guard result.movedCount > 0 else {
                showToast(result.errors.first ?? text("There was nothing to organize", "No había nada que organizar"))
                return false
            }
            lastOrganizationResult = result
            var message = result.movedCount == 1
                ? text("1 file organized", "1 archivo organizado")
                : text("\(result.movedCount) files organized", "\(result.movedCount) archivos organizados")
            if !result.errors.isEmpty {
                message += text(" · \(result.errors.count) with errors", " · \(result.errors.count) con errores")
            }
            showToast(message, undo: .organization)
            return true
        } catch {
            showToast(error.localizedDescription(for: language))
            return false
        }
    }

    func undoLastOrganization() {
        guard let result = lastOrganizationResult else { return }
        do {
            defer { watcher.acknowledgeCurrentContents() }
            try storage.undoOrganization(result)
            lastOrganizationResult = nil
            dropPulse += 1
            showToast(text("Everything is back on the chair", "Todo ha vuelto a la silla"))
        } catch {
            showToast(error.localizedDescription(for: language))
        }
    }

    // MARK: - Toast

    func showToast(_ message: String, undo: ToastUndo? = nil) {
        toastMessage = message
        toastUndo = undo
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(undo == nil ? 3.5 : 8))
            if !Task.isCancelled { self?.dismissToast() }
        }
    }

    func dismissToast() {
        toastTask?.cancel()
        toastMessage = nil
        toastUndo = nil
    }

    func performToastUndo() {
        let undo = toastUndo
        dismissToast()
        switch undo {
        case .organization: undoLastOrganization()
        case .restore(let items): restore(items)
        case nil: break
        }
    }

    // MARK: - Claude

    func refreshClaudeAvailability() async {
        // Touches the disk and the Keychain, so keep it off the main thread.
        claudeAvailability = await Task.detached { ClaudeOrganizer.availability() }.value
    }

    // MARK: - System integration

    private func syncWatcher() {
        switch settings.captureMode {
        case .manual:
            watcher.stop()
            isCaptureBlocked = false
        case .autoDesktop:
            watcher.start()
            isCaptureBlocked = !watcher.isWatching
        }
    }

    /// Login items need a real `.app`; with `swift run` there is nothing to register.
    var canLaunchAtLogin: Bool {
        Bundle.main.bundleIdentifier != nil && Bundle.main.bundleURL.pathExtension == "app"
    }

    private func syncLoginItem(enabled: Bool) {
        guard canLaunchAtLogin else { return }
        let service = SMAppService.mainApp
        do {
            if enabled, service.status != .enabled {
                try service.register()
            } else if !enabled, service.status == .enabled {
                try service.unregister()
            }
        } catch {
            logger.error("Cannot update login item: \(error.localizedDescription)")
        }
    }
}
