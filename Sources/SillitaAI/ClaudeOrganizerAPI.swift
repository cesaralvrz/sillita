import Foundation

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
