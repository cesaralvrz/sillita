import SillitaAI
import SillitaCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var settings = state.settings
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SettingsSection(state.text("Language", "Idioma")) {
                    // Bilingual, so it can be found from either language.
                    SettingsRow("Language / Idioma") {
                        Picker("Language / Idioma", selection: $settings.appLanguage) {
                            ForEach(AppLanguagePreference.allCases) {
                                Text($0.displayName(for: state.language)).tag($0)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                SettingsSection(state.text("Appearance", "Apariencia")) {
                    SettingsRow(state.text("Theme", "Tema")) {
                        Picker(state.text("Theme", "Tema"), selection: $settings.appearance) {
                            ForEach(AppAppearancePreference.allCases) {
                                Text($0.displayName(for: state.language)).tag($0)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                SettingsSection(state.text("Capture", "Captura")) {
                    Picker(state.text("Capture mode", "Modo de captura"), selection: $settings.captureMode) {
                        ForEach(CaptureMode.allCases) { Text($0.displayName(for: state.language)).tag($0) }
                    }
                    .pickerStyle(.radioGroup)
                    .labelsHidden()
                    if state.isCaptureBlocked {
                        SettingsNote(state.text(
                            "Sillita can't read the Desktop. Allow it in System Settings › Privacy & Security › Files & Folders.",
                            "Sillita no puede leer el Escritorio. Dale permiso en Ajustes del Sistema › Privacidad y seguridad › Archivos y carpetas."))
                    }
                    Button(state.text("Collect Desktop now", "Recoger escritorio ahora")) { state.sweepDesktop() }
                        .buttonStyle(.sillitaSecondary)
                }

                SettingsSection(state.text("Chair on the desktop", "Silla en el escritorio")) {
                    ChairSkinPicker(selection: $settings.chairSkin)
                    SettingsRow(state.text("Size", "Tamaño")) {
                        Picker(state.text("Size", "Tamaño"), selection: $settings.chairSize) {
                            ForEach(ChairSize.allCases) { Text($0.displayName(for: state.language)).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    SettingsRow(state.text("Position", "Posición")) {
                        Picker(state.text("Position", "Posición"), selection: $settings.windowLevel) {
                            ForEach(WindowLevelPreference.allCases) { Text($0.displayName(for: state.language)).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    SettingsToggle(state.text(
                        "Menu bar icon", "Icono en la barra de menú"), isOn: $settings.showMenuBarIcon)
                    SettingsToggle(state.text(
                        "Sound effects", "Efectos de sonido"), isOn: $settings.soundEffectsEnabled)
                    SettingsToggle(state.text(
                        "Open at login", "Iniciar al arrancar macOS"), isOn: $settings.launchAtLogin)
                    if settings.launchAtLogin, !state.canLaunchAtLogin {
                        SettingsNote(state.text(
                            "This takes effect when you open Sillita as an installed app.",
                            "Se activará cuando abras Sillita como aplicación instalada."))
                    }
                    Button(state.text("Reset position", "Restablecer posición")) {
                        settings.chairPositionX = nil
                        settings.chairPositionY = nil
                    }
                    .buttonStyle(.sillitaSecondary)
                }

                SettingsSection(state.text("Organization", "Organización")) {
                    SettingsRow(state.text("Destination folder", "Carpeta de destino")) {
                        Text(settings.organizationDestinationPath)
                            .foregroundStyle(SillitaTheme.secondaryInk)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Button(state.text("Change...", "Cambiar...")) {
                            if let path = FolderPicker.pick(
                                startingAt: settings.organizationDestinationURL, language: state.language) {
                                settings.organizationDestinationPath = path
                            }
                        }
                        .buttonStyle(.sillitaLink)
                    }
                    Button(state.text(
                        "Open the chair's folder in Finder", "Abrir carpeta de la silla en Finder")) { state.openChairFolder() }
                        .buttonStyle(.sillitaSecondary)
                }

                ClaudeSettingsSection()
            }
            .font(SillitaTheme.body)
            .controlSize(.small)
            .padding(.horizontal, SillitaTheme.gutter)
            .padding(.top, 6)
            .padding(.bottom, 24)
        }
    }
}

/// One card per chair skin, each with a preview of the chair.
private struct ChairSkinPicker: View {
    @Environment(AppState.self) private var state
    @Binding var selection: ChairSkin

    var body: some View {
        let title = state.text("Visual style", "Estilo")
        VStack(alignment: .leading, spacing: 8) {
            Text(title).accessibilityHidden(true)
            HStack(spacing: 10) {
                ForEach(ChairSkin.allCases) { skin in
                    Button { selection = skin } label: {
                        VStack(spacing: 6) {
                            ChairImage(stage: .medium, skin: skin)
                                .frame(width: 58, height: 58)
                                .accessibilityHidden(true)
                            Text(skin.displayName(for: state.language))
                                .font(.system(size: 12, weight: .medium))
                        }
                    }
                    .buttonStyle(ChairSkinCardStyle(isSelected: skin == selection))
                    .accessibilityAddTraits(skin == selection ? .isSelected : [])
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(title)
        }
    }
}

private struct ChairSkinCardStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        CardBody(configuration: configuration, isSelected: isSelected)
    }

    private struct CardBody: View {
        let configuration: ButtonStyleConfiguration
        let isSelected: Bool
        @State private var isHovered = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: 11)
            configuration.label
                .foregroundStyle(isSelected ? SillitaTheme.ink : SillitaTheme.secondaryInk)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background(isSelected ? SillitaTheme.rowSelection : .clear, in: shape)
                .background(isHovered ? SillitaTheme.secondaryFillHover : SillitaTheme.surface, in: shape)
                .overlay {
                    shape.strokeBorder(
                        isSelected ? SillitaTheme.accent : SillitaTheme.buttonBorder,
                        lineWidth: isSelected ? 2 : 1)
                }
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(SillitaTheme.background, SillitaTheme.accent)
                            .padding(6)
                            .accessibilityHidden(true)
                    }
                }
                .opacity(configuration.isPressed ? 0.75 : 1)
                .contentShape([.interaction, .focusEffect], shape)
                .onHover { isHovered = $0 }
                .animation(.easeOut(duration: 0.15), value: isSelected)
        }
    }
}

private struct ClaudeSettingsSection: View {
    private enum TestResult { case success(String), failure(String) }

    @Environment(AppState.self) private var state
    @State private var apiKey = ""
    @State private var isTesting = false
    @State private var testResult: TestResult?

    var body: some View {
        @Bindable var settings = state.settings
        SettingsSection {
            HStack(spacing: 7) {
                ClaudeLogo()
                    .frame(width: 17, height: 17)
                Text("Claude").font(SillitaTheme.title)
            }
        } content: {
            SettingsToggle(
                state.text("Use Claude for complex organization", "Usar Claude para organizaciones complejas"),
                isOn: $settings.claudeEnabled)
            SettingsNote(state.text(
                "Sillita is fully functional without Claude. Turn it on only if you want it to suggest folders based on your instructions.",
                "Sillita funciona al 100 % sin Claude. Actívalo solo si quieres que proponga carpetas según tus instrucciones."))

            if settings.claudeEnabled {
                SettingsRow(state.text("Connection", "Conexión")) {
                    Picker(state.text("Connection", "Conexión"), selection: $settings.claudeBackend) {
                        ForEach(ClaudeBackend.allCases) { Text($0.displayName(for: state.language)).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .fixedSize()
                }
                if settings.claudeBackend == .cli { cliStatus } else { apiKeyFields }
                SettingsRow(state.text("Model", "Modelo")) {
                    TextField(state.text("Model", "Modelo"), text: $settings.claudeModel).warmField()
                }
                HStack(spacing: 10) {
                    Button(state.text("Test connection", "Probar conexión")) { testConnection() }
                        .buttonStyle(.sillitaSecondary)
                        .disabled(isTesting)
                    if isTesting { ProgressView().controlSize(.small) }
                }
                switch testResult {
                case .success(let message):
                    StatusBadge(message, symbol: "checkmark.circle.fill", color: SillitaTheme.success)
                case .failure(let message):
                    StatusBadge(message, symbol: "xmark.circle.fill", color: SillitaTheme.failure)
                case nil:
                    EmptyView()
                }
            }
        }
        .task(id: settings.claudeEnabled) {
            if settings.claudeEnabled { await state.refreshClaudeAvailability() }
        }
        .onChange(of: settings.claudeBackend) { testResult = nil }
        .onChange(of: settings.claudeModel) { testResult = nil }
        // The message is in the language in which the test ran.
        .onChange(of: settings.resolvedLanguage) { testResult = nil }
    }

    @ViewBuilder private var cliStatus: some View {
        if let availability = state.claudeAvailability {
            HStack {
                if availability.isCLIAvailable {
                    StatusBadge(state.text(
                        "Claude CLI detected", "Claude CLI detectado"), symbol: "checkmark.circle.fill", color: SillitaTheme.success)
                        .help(availability.cliPath ?? "")
                } else {
                    StatusBadge(state.text("Not found", "No encontrado"), symbol: "xmark.circle.fill", color: SillitaTheme.failure)
                }
                Spacer()
                Button(state.text(
                    "Search again", "Volver a buscar")) { Task { await state.refreshClaudeAvailability() } }
                    .buttonStyle(.sillitaLink)
            }
        } else {
            StatusBadge(state.text(
                "Looking for Claude CLI…", "Buscando Claude CLI…"), symbol: "magnifyingglass", color: SillitaTheme.secondaryInk)
        }
    }

    @ViewBuilder private var apiKeyFields: some View {
        let isSaved = state.claudeAvailability?.hasAPIKey == true
        HStack(spacing: 8) {
            SecureField(
                isSaved
                    ? state.text(
                        "Key saved. Type another to replace it", "Clave guardada. Escribe otra para cambiarla")
                    : "sk-ant-…",
                text: $apiKey)
                .warmField()
                .onSubmit { saveKey() }
            Button(state.text("Save", "Guardar")) { saveKey() }
                .buttonStyle(.sillitaSecondary)
                .disabled(trimmedKey.isEmpty)
        }
        HStack {
            if isSaved {
                StatusBadge(state.text(
                    "Key saved in the Keychain", "Clave guardada en el Llavero"), symbol: "checkmark.circle.fill", color: SillitaTheme.success)
                Spacer()
                Button(state.text("Delete key", "Eliminar clave")) {
                    updateKeychain(state.text(
                        "Key deleted", "Clave eliminada")) { try KeychainStore().deleteAPIKey() }
                }
                .buttonStyle(.sillitaLink)
            } else {
                SettingsNote(state.text(
                    "The key is stored in the macOS Keychain, never in a file.",
                    "La clave se guarda en el Llavero de macOS, nunca en un archivo."))
            }
        }
    }

    private var trimmedKey: String { apiKey.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func saveKey() {
        let key = trimmedKey
        guard !key.isEmpty else { return }
        updateKeychain(state.text("Key saved", "Clave guardada")) { try KeychainStore().saveAPIKey(key) }
    }

    private func updateKeychain(_ message: String, _ change: () throws -> Void) {
        testResult = nil
        do {
            try change()
            apiKey = ""
            state.showToast(message)
            Task { await state.refreshClaudeAvailability() }
        } catch {
            let detail = error.localizedDescription(for: state.language)
            state.showToast(state.text(
                "Couldn't update the Keychain: \(detail)", "No se pudo actualizar el Llavero: \(detail)"))
        }
    }

    private func testConnection() {
        isTesting = true
        testResult = nil
        let settings = state.settings
        let backend = settings.claudeBackend
        let model = settings.claudeModel
        let language = settings.resolvedLanguage
        // Lets the user try a key before saving it.
        let key = backend == .api ? trimmedKey.nonEmpty : nil
        Task {
            let result: TestResult
            do {
                result = .success(try await state.claudeOrganizer.testConnection(
                    backend: backend, model: model, apiKeyOverride: key, language: language))
            } catch {
                result = .failure(error.localizedDescription(for: language))
            }
            isTesting = false
            // Ignore an answer about a configuration that is no longer the current one.
            if backend == settings.claudeBackend, model == settings.claudeModel,
               language == settings.resolvedLanguage { testResult = result }
        }
    }
}

// MARK: - Building blocks

private struct SettingsSection<Header: View, Content: View>: View {
    private let header: Header
    private let content: Content

    init(@ViewBuilder header: () -> Header, @ViewBuilder content: () -> Content) {
        self.header = header()
        self.content = content()
    }

    init(_ title: String, @ViewBuilder content: () -> Content) where Header == Text {
        self.header = Text(title).font(SillitaTheme.title)
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            VStack(alignment: .leading, spacing: 12) { content }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .warmCard()
        }
    }
}

/// Vector mark inspired by Claude's coral starburst emblem.
private struct ClaudeLogo: View {
    private static let coral = Color(red: 0.851, green: 0.467, blue: 0.341)

    var body: some View {
        Canvas { context, size in
            context.fill(Self.starburstPath(in: size), with: .color(Self.coral))
        }
        .accessibilityHidden(true)
    }

    private static func starburstPath(in size: CGSize) -> Path {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height) / 2
        let rayCount = 12
        var path = Path()

        for index in 0..<rayCount {
            let angle = Double(index) * (2.0 * .pi / Double(rayCount)) - (.pi / 2.0)
            let isMajor = index.isMultiple(of: 2)
            let outer = radius * (isMajor ? 0.96 : 0.80)
            let inner = radius * 0.20
            let halfWidth = radius * (isMajor ? 0.085 : 0.07)
            let cosA = CGFloat(cos(angle))
            let sinA = CGFloat(sin(angle))
            let perpX = -sinA * halfWidth
            let perpY = cosA * halfWidth

            let p1 = CGPoint(x: center.x + cosA * inner + perpX, y: center.y + sinA * inner + perpY)
            let p2 = CGPoint(x: center.x + cosA * outer + perpX * 0.45, y: center.y + sinA * outer + perpY * 0.45)
            let tip = CGPoint(x: center.x + cosA * (outer + radius * 0.03), y: center.y + sinA * (outer + radius * 0.03))
            let p3 = CGPoint(x: center.x + cosA * outer - perpX * 0.45, y: center.y + sinA * outer - perpY * 0.45)
            let p4 = CGPoint(x: center.x + cosA * inner - perpX, y: center.y + sinA * inner - perpY)

            path.move(to: p1)
            path.addLine(to: p2)
            path.addQuadCurve(to: p3, control: tip)
            path.addLine(to: p4)
            path.closeSubpath()
        }

        let hubRadius = radius * 0.24
        path.addEllipse(in: CGRect(
            x: center.x - hubRadius, y: center.y - hubRadius,
            width: hubRadius * 2, height: hubRadius * 2))
        return path
    }
}

private struct SettingsRow<Content: View>: View {
    private let title: String
    private let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(title).fixedSize()
            Spacer(minLength: 8)
            content.labelsHidden()
        }
    }
}

private struct SettingsToggle: View {
    private let title: String
    @Binding private var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(title).frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
    }
}

private struct SettingsNote: View {
    private let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(SillitaTheme.caption)
            .foregroundStyle(SillitaTheme.secondaryInk)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct StatusBadge: View {
    private let text: String
    private let symbol: String
    private let color: Color

    init(_ text: String, symbol: String, color: Color) {
        self.text = text
        self.symbol = symbol
        self.color = color
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(text).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 12, weight: .medium))
    }
}
