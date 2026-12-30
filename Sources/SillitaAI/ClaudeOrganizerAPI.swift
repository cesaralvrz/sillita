import Foundation
import SillitaCore

public enum ClaudeOrganizerError: LocalizedError, Sendable {
    case cliNotFound
    case missingAPIKey
    case invalidResponse(String)
    case processFailed(Int32, String)
    case networkError(String)
    case emptyItems

    public var errorDescription: String? {
        switch self {
        case .cliNotFound: "No se encontró el CLI de Claude instalado en este Mac."
        case .missingAPIKey: "No has configurado una API Key de Anthropic."
        case .invalidResponse(let detail): "Respuesta inesperada de Claude: \(detail)"
        case .processFailed(let code, let stderr): "Claude CLI falló (código \(code)): \(stderr)"
        case .networkError(let detail): "Error de conexión con Anthropic: \(detail)"
        case .emptyItems: "No hay archivos en la silla para organizar."
        }
    }
}

public struct ClaudeAvailability: Sendable, Equatable {
    public let isCLIAvailable: Bool
    public let cliPath: String?
    public let hasAPIKey: Bool

    public var isAnyBackendAvailable: Bool { isCLIAvailable || hasAPIKey }

    public init(isCLIAvailable: Bool, cliPath: String?, hasAPIKey: Bool) {
        self.isCLIAvailable = isCLIAvailable
        self.cliPath = cliPath
        self.hasAPIKey = hasAPIKey
    }
}

public struct KeychainStore: Sendable {
    public static let defaultService = "com.sillita.app"
    public static let apiKeyAccount = "anthropic-api-key"

    public let service: String

    public init(service: String = KeychainStore.defaultService) {
        self.service = service
    }

    public func saveAPIKey(_ key: String) throws { _ = key }
    public func loadAPIKey() -> String? { nil }
    public func deleteAPIKey() throws {}
}

public final class ClaudeOrganizer: Sendable {
    public init() {}

    public static func detectCLIPath() -> String? { nil }

    public static func availability(keychain: KeychainStore = KeychainStore()) -> ClaudeAvailability {
        let path = detectCLIPath()
        let key = keychain.loadAPIKey()
        return ClaudeAvailability(
            isCLIAvailable: path != nil,
            cliPath: path,
            hasAPIKey: key != nil && !(key?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        )
    }

    public func buildPlan(
        for items: [SillitaItem],
        destinationRoot: URL,
        backend: ClaudeBackend,
        model: String,
        userInstruction: String? = nil,
        apiKeyOverride: String? = nil
    ) async throws -> OrganizationPlan {
        _ = (backend, model, userInstruction, apiKeyOverride)
        return LocalOrganizer.buildPlan(for: items, destinationRoot: destinationRoot)
    }

    public func testConnection(
        backend: ClaudeBackend,
        model: String,
        apiKeyOverride: String? = nil
    ) async throws -> String {
        _ = (backend, model, apiKeyOverride)
        return "Stub"
    }
}
