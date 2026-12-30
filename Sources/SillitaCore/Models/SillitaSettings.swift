import Foundation
import Observation

/// How files get onto the chair.
public enum CaptureMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case manual, autoDesktop

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .manual: "Arrastrar manualmente a la silla"
        case .autoDesktop: "Capturar automáticamente lo que llegue al Escritorio"
        }
    }
}

/// On-screen size of the chair.
public enum ChairSize: String, CaseIterable, Codable, Identifiable, Sendable {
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

    public var displayName: String {
        switch self {
        case .small: "Pequeña"
        case .medium: "Mediana"
        case .large: "Grande"
        }
    }
}

/// Where the chair window sits relative to other windows.
public enum WindowLevelPreference: String, CaseIterable, Codable, Identifiable, Sendable {
    /// Stays on the desktop, below regular windows.
    case desktop
    /// Floats above other windows.
    case floating

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .desktop: "En el escritorio"
        case .floating: "Siempre visible"
        }
    }
}

/// How Sillita talks to Claude.
public enum ClaudeBackend: String, CaseIterable, Codable, Identifiable, Sendable {
    case cli, api

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cli: "Claude CLI local"
        case .api: "API Key de Anthropic"
        }
    }
}

/// User preferences. Every change is written to `UserDefaults` immediately.
@MainActor
@Observable
public final class SillitaSettings {
    public static let defaultDestinationPath = "~/Documents/Sillita"
    public static let defaultClaudeModel = "claude-sonnet-4-20250514"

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
        captureMode = value(Key.captureMode, or: .manual)
        chairPositionX = defaults.object(forKey: Key.chairPositionX) as? Double
        chairPositionY = defaults.object(forKey: Key.chairPositionY) as? Double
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
        static let captureMode = "captureMode"
        static let chairPositionX = "chairPositionX"
        static let chairPositionY = "chairPositionY"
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
