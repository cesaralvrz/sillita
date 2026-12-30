import Foundation
import Observation

/// How files get onto the chair.
public enum CaptureMode: String, CaseIterable, Codable, Identifiable, Sendable, LocalizedNaming {
    case manual, autoDesktop

    public var id: String { rawValue }

    public func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .manual: language.text("Drag files to the chair manually", "Arrastrar manualmente a la silla")
        case .autoDesktop:
            language.text(
                "Automatically capture whatever lands on the Desktop",
                "Capturar automáticamente lo que llegue al Escritorio")
        }
    }
}

/// On-screen size of the chair.
public enum ChairSize: String, CaseIterable, Codable, Identifiable, Sendable, LocalizedNaming {
    case small, medium, large

    public var id: String { rawValue }

    /// Side length in points.
    public var dimension: CGFloat {
        switch self {
        case .small: 110
        case .medium: 145
        case .large: 185
        }
    }

    public func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .small: language.text("Small", "Pequeña")
        case .medium: language.text("Medium", "Mediana")
        case .large: language.text("Large", "Grande")
        }
    }
}

/// Where the chair window sits relative to other windows.
public enum WindowLevelPreference: String, CaseIterable, Codable, Identifiable, Sendable, LocalizedNaming {
    /// Stays on the desktop, below regular windows.
    case desktop
    /// Floats above other windows.
    case floating

    public var id: String { rawValue }

    public func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .desktop: language.text("On the desktop", "En el escritorio")
        case .floating: language.text("Always visible", "Siempre visible")
        }
    }
}

/// Light or dark look of the app.
public enum AppAppearancePreference: String, CaseIterable, Codable, Identifiable, Sendable, LocalizedNaming {
    /// Follows macOS, also when it switches by itself.
    case system
    case light, dark

    public var id: String { rawValue }

    public func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .system: language.text("System", "Sistema")
        case .light: language.text("Light", "Claro")
        case .dark: language.text("Dark", "Oscuro")
        }
    }
}

/// How Sillita talks to Claude.
public enum ClaudeBackend: String, CaseIterable, Codable, Identifiable, Sendable, LocalizedNaming {
    case cli, api

    public var id: String { rawValue }

    public func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .cli: language.text("Local Claude CLI", "Claude CLI local")
        case .api: language.text("Anthropic API key", "API Key de Anthropic")
        }
    }
}

/// User preferences. Every change is written to `UserDefaults` immediately.
@MainActor
@Observable
public final class SillitaSettings {
    public static let defaultDestinationPath = "~/Documents/Sillita"
    public static let defaultClaudeModel = "claude-sonnet-5-5"

    public var appLanguage: AppLanguagePreference {
        didSet { defaults.set(appLanguage.rawValue, forKey: AppLanguagePreference.defaultsKey) }
    }
    public var appearance: AppAppearancePreference {
        didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) }
    }
    public var captureMode: CaptureMode {
        didSet { defaults.set(captureMode.rawValue, forKey: Key.captureMode) }
    }
    /// Saved chair position, or `nil` if the user never moved it.
    public var chairPositionX: Double? {
        didSet { defaults.set(chairPositionX, forKey: Key.chairPositionX) }
    }
    public var chairPositionY: Double? {
        didSet { defaults.set(chairPositionY, forKey: Key.chairPositionY) }
    }
    public var chairSkin: ChairSkin {
        didSet { defaults.set(chairSkin.rawValue, forKey: Key.chairSkin) }
    }
    public var chairSize: ChairSize {
        didSet { defaults.set(chairSize.rawValue, forKey: Key.chairSize) }
    }
    public var windowLevel: WindowLevelPreference {
        didSet { defaults.set(windowLevel.rawValue, forKey: Key.windowLevel) }
    }
    /// Stored preference only; the app is responsible for registering the login item.
    public var launchAtLogin: Bool {
        didSet { defaults.set(launchAtLogin, forKey: Key.launchAtLogin) }
    }
    /// May start with `~`. Use ``organizationDestinationURL`` for file operations.
    public var organizationDestinationPath: String {
        didSet { defaults.set(organizationDestinationPath, forKey: Key.organizationDestinationPath) }
    }
    public var claudeEnabled: Bool {
        didSet { defaults.set(claudeEnabled, forKey: Key.claudeEnabled) }
    }
    public var claudeBackend: ClaudeBackend {
        didSet { defaults.set(claudeBackend.rawValue, forKey: Key.claudeBackend) }
    }
    public var claudeModel: String {
        didSet { defaults.set(claudeModel, forKey: Key.claudeModel) }
    }
    public var showMenuBarIcon: Bool {
        didSet { defaults.set(showMenuBarIcon, forKey: Key.showMenuBarIcon) }
    }
    public var soundEffectsEnabled: Bool {
        didSet { defaults.set(soundEffectsEnabled, forKey: Key.soundEffectsEnabled) }
    }

    /// Language to show the interface in. Observable: it changes with ``appLanguage``.
    public var resolvedLanguage: ResolvedLanguage { .resolve(preference: appLanguage) }

    /// ``organizationDestinationPath`` with `~` expanded. A blank path means the default.
    public var organizationDestinationURL: URL {
        let trimmed = organizationDestinationPath.trimmingCharacters(in: .whitespacesAndNewlines)
        let path = trimmed.isEmpty ? Self.defaultDestinationPath : trimmed
        return URL(filePath: (path as NSString).expandingTildeInPath, directoryHint: .isDirectory)
    }

    @ObservationIgnored private let defaults: UserDefaults

    /// - Parameter defaults: Backing store. Pass a dedicated suite in tests.
    public init(defaults: UserDefaults = .standard) {
        func value<T: RawRepresentable>(_ key: String, or fallback: T) -> T where T.RawValue == String {
            defaults.string(forKey: key).flatMap { T(rawValue: $0) } ?? fallback
        }
        func bool(_ key: String, or fallback: Bool) -> Bool {
            defaults.object(forKey: key) as? Bool ?? fallback
        }

        self.defaults = defaults
        appLanguage = value(AppLanguagePreference.defaultsKey, or: .system)
        appearance = value(Key.appearance, or: .system)
        captureMode = value(Key.captureMode, or: .manual)
        chairPositionX = defaults.object(forKey: Key.chairPositionX) as? Double
        chairPositionY = defaults.object(forKey: Key.chairPositionY) as? Double
        chairSkin = value(Key.chairSkin, or: .classic)
        chairSize = value(Key.chairSize, or: .medium)
        windowLevel = value(Key.windowLevel, or: .desktop)
        launchAtLogin = bool(Key.launchAtLogin, or: false)
        organizationDestinationPath =
            defaults.string(forKey: Key.organizationDestinationPath) ?? Self.defaultDestinationPath
        claudeEnabled = bool(Key.claudeEnabled, or: false)
        claudeBackend = value(Key.claudeBackend, or: .cli)
        claudeModel = defaults.string(forKey: Key.claudeModel) ?? Self.defaultClaudeModel
        showMenuBarIcon = bool(Key.showMenuBarIcon, or: true)
        soundEffectsEnabled = bool(Key.soundEffectsEnabled, or: true)
    }

    private enum Key {
        static let appearance = "appearance"
        static let captureMode = "captureMode"
        static let chairPositionX = "chairPositionX"
        static let chairPositionY = "chairPositionY"
        static let chairSkin = "chairSkin"
        static let chairSize = "chairSize"
        static let windowLevel = "windowLevel"
        static let launchAtLogin = "launchAtLogin"
        static let organizationDestinationPath = "organizationDestinationPath"
        static let claudeEnabled = "claudeEnabled"
        static let claudeBackend = "claudeBackend"
        static let claudeModel = "claudeModel"
        static let showMenuBarIcon = "showMenuBarIcon"
        static let soundEffectsEnabled = "soundEffectsEnabled"
    }
}
