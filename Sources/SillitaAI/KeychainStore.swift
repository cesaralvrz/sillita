import Foundation
import Security
import SillitaCore

public enum KeychainError: MultilingualError, Sendable, Equatable {
    case emptyKey
    case unexpectedStatus(OSStatus)

    public func description(for language: ResolvedLanguage) -> String {
        switch self {
        case .emptyKey:
            return language.text("The API key is empty.", "La API Key está vacía.")
        case .unexpectedStatus(let status):
            let detail = SecCopyErrorMessageString(status, nil) as String?
                ?? language.text("unknown error", "error desconocido")
            return language.text(
                "Couldn't access the Keychain (\(status)): \(detail)",
                "No se pudo acceder al Llavero (\(status)): \(detail)")
        }
    }
}

/// Stores the Anthropic API key in the user's macOS Keychain.
public struct KeychainStore: Sendable {
    public static let defaultService = "com.sillita.app"
    public static let apiKeyAccount = "anthropic-api-key"

    public let service: String

    public init(service: String = KeychainStore.defaultService) {
        self.service = service
    }

    /// Creates or replaces the stored key, ignoring surrounding whitespace.
    public func saveAPIKey(_ key: String) throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw KeychainError.emptyKey }
        let value: [CFString: Any] = [kSecValueData: Data(trimmed.utf8)]

        var status = SecItemUpdate(baseQuery as CFDictionary, value as CFDictionary)
        if status == errSecItemNotFound {
            let attributes = baseQuery.merging(value) { _, new in new }
            status = SecItemAdd(attributes as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw KeychainError.unexpectedStatus(status) }
    }

    /// The stored key, or `nil` if there is none or it cannot be read.
    public func loadAPIKey() -> String? {
        var query = baseQuery
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne

        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Removes the stored key. Succeeds if there was none.
    public func deleteAPIKey() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    /// Whether a key is stored. Never reads the secret, so macOS does not ask for permission.
    var containsAPIKey: Bool {
        SecItemCopyMatching(baseQuery as CFDictionary, nil) == errSecSuccess
    }

    private var baseQuery: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: Self.apiKeyAccount,
        ]
    }
}
