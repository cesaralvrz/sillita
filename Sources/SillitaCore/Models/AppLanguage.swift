import Foundation

/// Language chosen by the user in Settings.
public enum AppLanguagePreference: String, CaseIterable, Codable, Identifiable, Sendable, LocalizedNaming {
    /// Follows the macOS language list.
    case system
    case english, spanish

    /// `UserDefaults` key where ``SillitaSettings`` stores the preference.
    static let defaultsKey = "appLanguage"

    public var id: String { rawValue }

    /// Languages are always written in their own language, so users can find theirs.
    public func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .system: language.text("System", "Sistema")
        case .english: "English"
        case .spanish: "Español"
        }
    }
}

/// Language the interface is actually shown in.
public enum ResolvedLanguage: String, Codable, Sendable {
    case english, spanish

    /// The first Spanish or English entry of `preferredLanguages` wins; English if there is none.
    /// An explicit preference ignores the list.
    public static func resolve(
        preference: AppLanguagePreference,
        preferredLanguages: [String] = Locale.preferredLanguages
    ) -> ResolvedLanguage {
        switch preference {
        case .english: return .english
        case .spanish: return .spanish
        case .system:
            for identifier in preferredLanguages {
                // Compare the whole subtag: "est" (Estonian) is not Spanish.
                switch identifier.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first {
                case "es": return .spanish
                case "en": return .english
                default: continue
                }
            }
            return .english
        }
    }

    /// Language for code without access to ``SillitaSettings``: the preference saved in the
    /// standard defaults, or the system's. Safe from any thread, but not observable, so views
    /// must use ``SillitaSettings/resolvedLanguage`` instead.
    public static var current: ResolvedLanguage {
        let saved = UserDefaults.standard.string(forKey: AppLanguagePreference.defaultsKey)
        return resolve(preference: saved.flatMap(AppLanguagePreference.init) ?? .system)
    }

    /// Picks the text for this language.
    public func text(_ english: String, _ spanish: String) -> String {
        switch self {
        case .english: english
        case .spanish: spanish
        }
    }

    /// A file size such as "2 MB", with the decimal separator of the user's region.
    public func byteCount(_ bytes: Int64) -> String {
        // The system formatter spells small sizes out ("Zero KB") in its own choice of language.
        // From 1 KB on, units are the same in English and Spanish.
        if bytes < 1000 { return bytes == 1 ? "1 byte" : "\(bytes) bytes" }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

/// A value with a user-facing name in every supported language.
public protocol LocalizedNaming {
    func displayName(for language: ResolvedLanguage) -> String
}

extension LocalizedNaming {
    /// Name in ``ResolvedLanguage/current``.
    public var displayName: String { displayName(for: .current) }
}

/// An error that can describe itself in every supported language.
public protocol MultilingualError: LocalizedError {
    func description(for language: ResolvedLanguage) -> String
}

extension MultilingualError {
    public var errorDescription: String? { description(for: .current) }
}

extension Error {
    /// Description in `language` for Sillita's own errors, or the system's text for the rest.
    public func localizedDescription(for language: ResolvedLanguage) -> String {
        (self as? any MultilingualError)?.description(for: language) ?? localizedDescription
    }
}
