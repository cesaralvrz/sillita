import Foundation
import SillitaCore

/// Minimal client for the Anthropic Messages API.
struct AnthropicClient: Sendable {
    private static let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    let session: URLSession
    let apiKey: String
    /// Language of the error messages.
    let language: ResolvedLanguage

    /// Sends a single user message and returns the text of the answer.
    func send(prompt: String, model: String, maxTokens: Int, timeout: TimeInterval) async throws -> Response {
        var request = URLRequest(url: Self.endpoint, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONEncoder().encode(RequestBody(
            model: model, maxTokens: maxTokens, messages: [.init(role: "user", content: prompt)]))

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            try Task.checkCancellation()
            throw ClaudeOrganizerError.networkError(error.localizedDescription)
        }
        guard let status = (response as? HTTPURLResponse)?.statusCode else {
            throw ClaudeOrganizerError.networkError(
                language.text("not an HTTP response", "respuesta no HTTP"))
        }
        guard status == 200 else {
            throw ClaudeOrganizerError.networkError(message(status: status, model: model, body: data))
        }
        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw ClaudeOrganizerError.invalidResponse(language.text(
                "the API message doesn't have the expected format",
                "el mensaje de la API no tiene el formato esperado"))
        }
    }

    private func message(status: Int, model: String, body: Data) -> String {
        switch status {
        case 401:
            return language.text(
                "the API key is invalid or was revoked (401)",
                "la API Key no es válida o fue revocada (401)")
        case 403:
            return language.text(
                "the API key isn't allowed to do this (403)",
                "la API Key no tiene permiso para esta operación (403)")
        case 404:
            return language.text(
                "the model \"\(model)\" doesn't exist or is no longer available (404)",
                "el modelo \"\(model)\" no existe o ya no está disponible (404)")
        case 429:
            return language.text(
                "you've reached the usage limit; try again later (429)",
                "has superado el límite de uso; inténtalo más tarde (429)")
        case 500...:
            return language.text(
                "the service is unavailable; try again later (\(status))",
                "el servicio no está disponible; inténtalo más tarde (\(status))")
        default:
            let detail = (try? JSONDecoder().decode(ErrorBody.self, from: body))?.error.message
            return detail.map { "\($0) (\(status))" } ?? "HTTP \(status)"
        }
    }

    // MARK: - Wire format

    struct Response: Decodable {
        struct Block: Decodable {
            let type: String
            let text: String?
        }

        let content: [Block]
        let stopReason: String?

        enum CodingKeys: String, CodingKey {
            case content
            case stopReason = "stop_reason"
        }

        var text: String {
            content.filter { $0.type == "text" }.compactMap(\.text).joined()
        }
    }

    private struct RequestBody: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        let model: String
        let maxTokens: Int
        let messages: [Message]

        enum CodingKeys: String, CodingKey {
            case model, messages
            case maxTokens = "max_tokens"
        }
    }

    private struct ErrorBody: Decodable {
        struct Detail: Decodable { let message: String }
        let error: Detail
    }
}
