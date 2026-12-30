import AppKit
import SillitaCore

/// Quick actions, shared by the chair's context menu and the menu bar item.
@MainActor
enum SillitaMenu {
    static func fill(_ menu: NSMenu, state: AppState) {
        let language = state.language
        let count = state.storage.items.count
        let isAutomatic = state.settings.captureMode == .autoDesktop
        menu.autoenablesItems = false
        menu.items = [
            ActionMenuItem(language.text(
                "Open Sillita", "Abrir Sillita"), symbol: "macwindow") { state.open(.overview) },
            ActionMenuItem(language.text(
                "View files (\(count))", "Ver archivos (\(count))"), symbol: "list.bullet") { state.open(.files) },
            ActionMenuItem(language.text(
                "Tidy up and organize", "Recoger y organizar"), symbol: "sparkles", isEnabled: count > 0) {
                state.open(.organize)
            },
            .separator(),
            ActionMenuItem(language.text(
                "Automatic mode (Desktop)", "Modo automático (Escritorio)"), isOn: isAutomatic) {
                state.settings.captureMode = isAutomatic ? .manual : .autoDesktop
            },
            ActionMenuItem(language.text(
                "Collect Desktop now", "Recoger escritorio ahora"), symbol: "arrow.down.to.line") { state.sweepDesktop() },
            .separator(),
            ActionMenuItem(language.text("Settings", "Configuración"), symbol: "gearshape") { state.open(.settings) },
            ActionMenuItem(
                state.isChairVisible
                    ? language.text("Hide chair", "Ocultar silla") : language.text("Show chair", "Mostrar silla"),
                symbol: state.isChairVisible ? "eye.slash" : "eye"
            ) { state.isChairVisible.toggle() },
            ActionMenuItem(language.text(
                "Quit Sillita", "Salir de Sillita"), symbol: "power") { NSApp.terminate(nil) },
        ]
    }
}

/// Menu bar icon with the number of items on the chair.
@MainActor
final class MenuBarController: NSObject, NSMenuDelegate {
    private let state: AppState
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

    init(state: AppState) {
        self.state = state
        super.init()

        let icon = AssetLoader.symbol("chair.lounge.fill", fallback: "chair.fill")
        icon.isTemplate = true
        statusItem.button?.image = icon
        statusItem.button?.imagePosition = .imageLeading

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        let settings = state.settings
        let storage = state.storage
        trackChanges({ settings.showMenuBarIcon }) { [weak self] in self?.statusItem.isVisible = $0 }
        trackChanges({ (storage.items.count, settings.resolvedLanguage) }) { [weak self] count, language in
            self?.statusItem.button?.title = count > 0 ? "\(count)" : ""
            self?.statusItem.button?.toolTip = "Sillita: \(fileCount(count, language))"
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        SillitaMenu.fill(menu, state: state)
    }
}
