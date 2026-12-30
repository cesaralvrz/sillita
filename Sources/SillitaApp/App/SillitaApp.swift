import AppKit

/// Entry point. Uses the plain AppKit life cycle: Sillita is an accessory app whose windows
/// (floating chair, menu bar item, main window) are all managed by hand.
@main
enum SillitaMain {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        // `NSApplication.delegate` is weak; keep it alive while the run loop runs.
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let state = AppState()
    private var chairController: ChairPanelController?
    private var windowController: SillitaWindowController?
    private var menuBarController: MenuBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let icon = AssetLoader.image(named: "AppIcon_1024") {
            NSApp.applicationIconImage = icon
        }
        // Before creating any window, so none appears in the wrong mode.
        trackChanges({ [state] in state.settings.appearance }) { NSApp.appearance = $0.nsAppearance }
        trackChanges({ [state] in state.language }) { [state] _ in
            NSApp.mainMenu = MainMenu.make(state: state)
        }

        let chair = ChairPanelController(state: state)
        let window = SillitaWindowController(state: state)
        state.presentWindow = { [weak chair, weak window] in
            window?.show(near: chair?.visibleChairFrame)
        }
        chairController = chair
        windowController = window
        menuBarController = MenuBarController(state: state)
        state.start()
    }

    /// Opening the app again from Finder is the way back in if everything was hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        state.isChairVisible = true
        state.open(.overview)
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
