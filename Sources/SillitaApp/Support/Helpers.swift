import AppKit
import Observation
import SillitaCore

/// "1 file", "12 files".
func fileCount(_ count: Int, _ language: ResolvedLanguage) -> String {
    count == 1 ? language.text("1 file", "1 archivo") : language.text("\(count) files", "\(count) archivos")
}

/// Calls `apply` now and whenever the observable values read by `read` change.
///
/// Lives as long as the app, so capture owners weakly in both closures or not at all.
@MainActor
func trackChanges<Value>(
    _ read: @escaping @MainActor () -> Value,
    apply: @escaping @MainActor (Value) -> Void
) {
    // `onChange` fires before the new value is stored, hence the hop to the next turn.
    let value = withObservationTracking { read() } onChange: {
        Task { @MainActor in trackChanges(read, apply: apply) }
    }
    apply(value)
}

/// Menu item that runs a closure.
final class ActionMenuItem: NSMenuItem {
    private let handler: @MainActor () -> Void

    init(
        _ title: String, symbol: String? = nil, key: String = "",
        isOn: Bool = false, isEnabled: Bool = true,
        handler: @escaping @MainActor () -> Void
    ) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: key)
        target = self
        state = isOn ? .on : .off
        self.isEnabled = isEnabled
        if let symbol { image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    @MainActor @objc private func run() { handler() }
}

/// Folder picker for the organization destination.
@MainActor
enum FolderPicker {
    /// - Returns: The chosen path, abbreviated with `~`, or `nil` if cancelled.
    static func pick(startingAt url: URL, language: ResolvedLanguage) -> String? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = url
        panel.prompt = language.text("Choose", "Elegir")
        panel.message = language.text(
            "Choose where to keep organized files", "Elige dónde guardar los archivos organizados")
        guard panel.runModal() == .OK, let chosen = panel.url else { return nil }
        return (chosen.path as NSString).abbreviatingWithTildeInPath
    }
}
