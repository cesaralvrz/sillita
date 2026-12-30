import AppKit
import SillitaCore

/// The menu bar shown while the main window is active. Without it, standard shortcuts such as
/// ⌘C, ⌘V or ⌘W would not work in text fields and windows.
@MainActor
enum MainMenu {
    static func make(state: AppState) -> NSMenu {
        let language = state.language
        let main = NSMenu()

        let app = NSMenu(title: "Sillita")
        app.addItem(ActionMenuItem(language.text("Settings…", "Configuración…"), key: ",") { state.open(.settings) })
        app.addItem(.separator())
        app.addItem(
            withTitle: language.text("Hide Sillita", "Ocultar Sillita"),
            action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(
            withTitle: language.text("Quit Sillita", "Salir de Sillita"),
            action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let edit = NSMenu(title: language.text("Edit", "Edición"))
        edit.addItem(
            withTitle: language.text("Undo", "Deshacer"),
            action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(
            withTitle: language.text("Redo", "Rehacer"),
            action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(
            withTitle: language.text("Cut", "Cortar"),
            action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(
            withTitle: language.text("Copy", "Copiar"),
            action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(
            withTitle: language.text("Paste", "Pegar"),
            action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(
            withTitle: language.text("Select All", "Seleccionar todo"),
            action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        let window = NSMenu(title: language.text("Window", "Ventana"))
        window.addItem(
            withTitle: language.text("Minimize", "Minimizar"),
            action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        window.addItem(
            withTitle: language.text("Close", "Cerrar"),
            action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        for submenu in [app, edit, window] {
            let item = NSMenuItem(title: submenu.title, action: nil, keyEquivalent: "")
            item.submenu = submenu
            main.addItem(item)
        }
        return main
    }
}
