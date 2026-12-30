import Foundation
import SillitaCore

/// Associated texts are details already written in the language of the request.
public enum ClaudeOrganizerError: MultilingualError, Sendable {
    case cliNotFound
    case missingAPIKey
    case invalidResponse(String)
    case processFailed(Int32, String)
    case networkError(String)
    case emptyItems

    public func description(for language: ResolvedLanguage) -> String {
        switch self {
        case .cliNotFound:
            language.text(
                "Couldn't find the Claude CLI on this Mac.",
                "No se encontró el CLI de Claude instalado en este Mac.")
        case .missingAPIKey:
            language.text(
                "You haven't set up an Anthropic API key.",
                "No has configurado una API Key de Anthropic.")
        case .invalidResponse(let detail):
            language.text(
                "Unexpected response from Claude: \(detail)",
                "Respuesta inesperada de Claude: \(detail)")
        case .processFailed(let code, let stderr):
            language.text(
                "Claude CLI failed (code \(code)): \(stderr)",
                "Claude CLI falló (código \(code)): \(stderr)")
        case .networkError(let detail):
            language.text(
                "Couldn't connect to Anthropic: \(detail)",
                "Error de conexión con Anthropic: \(detail)")
        case .emptyItems:
            language.text(
                "There are no files on the chair to organize.",
                "No hay archivos en la silla para organizar.")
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
