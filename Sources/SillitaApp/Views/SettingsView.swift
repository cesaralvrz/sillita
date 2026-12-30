import SillitaAI
import SillitaCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var settings = state.settings
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SettingsSection("Captura") {
                    Picker("Modo de captura", selection: $settings.captureMode) {
                        ForEach(CaptureMode.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.radioGroup)
                    .labelsHidden()
                    if state.isCaptureBlocked {
                        SettingsNote("Sillita no puede leer el Escritorio. Dale permiso en Ajustes del Sistema › Privacidad y seguridad › Archivos y carpetas.")
                    }
                    Button("Recoger escritorio ahora") { state.sweepDesktop() }
                        .buttonStyle(.sillitaSecondary)
                }

                SettingsSection("Silla en el escritorio") {
                    SettingsRow("Tamaño") {
                        Picker("Tamaño", selection: $settings.chairSize) {
                            ForEach(ChairSize.allCases) { Text($0.displayName).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    SettingsRow("Posición") {
                        Picker("Posición", selection: $settings.windowLevel) {
                            ForEach(WindowLevelPreference.allCases) { Text($0.displayName).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    SettingsToggle("Icono en la barra de menú", isOn: $settings.showMenuBarIcon)
                    SettingsToggle("Efectos de sonido", isOn: $settings.soundEffectsEnabled)
                    SettingsToggle("Iniciar al arrancar macOS", isOn: $settings.launchAtLogin)
                    if settings.launchAtLogin, !state.canLaunchAtLogin {
                        SettingsNote("Se activará cuando abras Sillita como aplicación instalada.")
                    }
                    Button("Restablecer posición") {
                        settings.chairPositionX = nil
                        settings.chairPositionY = nil
                    }
                    .buttonStyle(.sillitaSecondary)
                }

                SettingsSection("Organización") {
                    SettingsRow("Carpeta de destino") {
                        Text(settings.organizationDestinationPath)
                            .foregroundStyle(SillitaTheme.secondaryInk)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Button("Cambiar...") {
                            if let path = FolderPicker.pick(startingAt: settings.organizationDestinationURL) {
                                settings.organizationDestinationPath = path
                            }
                        }
                        .buttonStyle(.sillitaLink)
                    }
                    Button("Abrir carpeta de la silla en Finder") { state.openChairFolder() }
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

private struct ClaudeSettingsSection: View {
    private enum TestResult { case success(String), failure(String) }

    @Environment(AppState.self) private var state
    @State private var apiKey = ""
    @State private var isTesting = false
    @State private var testResult: TestResult?

    var body: some View {
        @Bindable var settings = state.settings
        SettingsSection("Claude (Opcional)") {
            SettingsToggle("Usar Claude para organizaciones complejas", isOn: $settings.claudeEnabled)
            SettingsNote("Sillita funciona al 100 % sin Claude. Actívalo solo si quieres que proponga carpetas según tus instrucciones.")

            if settings.claudeEnabled {
                SettingsRow("Conexión") {
                    Picker("Conexión", selection: $settings.claudeBackend) {
                        ForEach(ClaudeBackend.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .fixedSize()
                }
                if settings.claudeBackend == .cli { cliStatus } else { apiKeyFields }
                SettingsRow("Modelo") {
                    TextField("Modelo", text: $settings.claudeModel).warmField()
                }
                HStack(spacing: 10) {
                    Button("Probar conexión") { testConnection() }
                        .buttonStyle(.sillitaSecondary)
                        .disabled(isTesting)
                    if isTesting { ProgressView().controlSize(.small) }
                }
                switch testResult {
                case .success(let message):
                    StatusBadge(message, symbol: "checkmark.circle.fill", color: .green)
                case .failure(let message):
                    StatusBadge(message, symbol: "xmark.circle.fill", color: .red)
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
    }

    @ViewBuilder private var cliStatus: some View {
        if let availability = state.claudeAvailability {
            HStack {
                if availability.isCLIAvailable {
                    StatusBadge("Claude CLI detectado", symbol: "checkmark.circle.fill", color: .green)
                        .help(availability.cliPath ?? "")
                } else {
                    StatusBadge("No encontrado", symbol: "xmark.circle.fill", color: .red)
                }
                Spacer()
                Button("Volver a buscar") { Task { await state.refreshClaudeAvailability() } }
                    .buttonStyle(.sillitaLink)
            }
        } else {
            StatusBadge("Buscando Claude CLI…", symbol: "magnifyingglass", color: SillitaTheme.secondaryInk)
        }
    }

    @ViewBuilder private var apiKeyFields: some View {
        let isSaved = state.claudeAvailability?.hasAPIKey == true
        HStack(spacing: 8) {
            SecureField(isSaved ? "Clave guardada. Escribe otra para cambiarla" : "sk-ant-…", text: $apiKey)
                .warmField()
                .onSubmit { saveKey() }
            Button("Guardar") { saveKey() }
                .buttonStyle(.sillitaSecondary)
                .disabled(trimmedKey.isEmpty)
        }
        HStack {
            if isSaved {
                StatusBadge("Clave guardada en el Llavero", symbol: "checkmark.circle.fill", color: .green)
                Spacer()
                Button("Eliminar clave") {
                    updateKeychain("Clave eliminada") { try KeychainStore().deleteAPIKey() }
                }
                .buttonStyle(.sillitaLink)
            } else {
                SettingsNote("La clave se guarda en el Llavero de macOS, nunca en un archivo.")
            }
        }
    }

    private var trimmedKey: String { apiKey.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func saveKey() {
        let key = trimmedKey
        guard !key.isEmpty else { return }
        updateKeychain("Clave guardada") { try KeychainStore().saveAPIKey(key) }
    }

    private func updateKeychain(_ message: String, _ change: () throws -> Void) {
        testResult = nil
        do {
            try change()
            apiKey = ""
            state.showToast(message)
            Task { await state.refreshClaudeAvailability() }
        } catch {
            state.showToast("No se pudo actualizar el Llavero: \(error.localizedDescription)")
        }
    }

    private func testConnection() {
        isTesting = true
        testResult = nil
        let settings = state.settings
        let backend = settings.claudeBackend
        let model = settings.claudeModel
        // Lets the user try a key before saving it.
        let key = backend == .api ? trimmedKey.nonEmpty : nil
        Task {
            let result: TestResult
            do {
                result = .success(try await state.claudeOrganizer.testConnection(
                    backend: backend, model: model, apiKeyOverride: key))
            } catch {
                result = .failure(error.localizedDescription)
            }
            isTesting = false
            // Ignore an answer about a configuration that is no longer the current one.
            if backend == settings.claudeBackend, model == settings.claudeModel { testResult = result }
        }
    }
}

// MARK: - Building blocks

private struct SettingsSection<Content: View>: View {
    private let title: String
    private let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(SillitaTheme.title)
            VStack(alignment: .leading, spacing: 12) { content }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .warmCard()
        }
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
