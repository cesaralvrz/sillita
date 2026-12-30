import Foundation
import SillitaCore

/// Asks Claude how to organize the chair, through the local CLI or the Anthropic API.
///
/// Only item metadata leaves the Mac; see ``ClaudePromptBuilder``.
public final class ClaudeOrganizer: Sendable {
    private static let requestTimeout: TimeInterval = 120
    private static let testTimeout: TimeInterval = 20
    private static let maxTokens = 4096

    private let session: URLSession
    private let keychain: KeychainStore
    private let cliPath: @Sendable () -> String?
    private let runCLI: CLIRunner

    public convenience init() {
        self.init(session: URLSession(configuration: .ephemeral))
    }

    init(
        session: URLSession,
        keychain: KeychainStore = KeychainStore(),
        cliPath: @escaping @Sendable () -> String? = { ClaudeOrganizer.detectCLIPath() },
        runCLI: @escaping CLIRunner = ProcessRunner.run
    ) {
        self.session = session
        self.keychain = keychain
        self.cliPath = cliPath
        self.runCLI = runCLI
    }

    // MARK: - Availability

    /// Path of the `claude` executable, looked up in the usual places and then in `PATH`.
    public static func detectCLIPath() -> String? {
        detectCLIPath(
            homeDirectory: NSHomeDirectory(),
            searchPath: ProcessInfo.processInfo.environment["PATH"],
            isExecutable: isExecutableFile
        )
    }

    static func detectCLIPath(
        homeDirectory: String,
        searchPath: String?,
        isExecutable: (String) -> Bool
    ) -> String? {
        let known = [
            "/opt/homebrew/bin/claude",
            "/usr/local/bin/claude",
            "\(homeDirectory)/.local/bin/claude",
            "\(homeDirectory)/.claude/local/claude",
        ]
        let inPath = (searchPath ?? "").split(separator: ":")
            .filter { $0.hasPrefix("/") }
            .map { "\($0)/claude" }
        return (known + inPath).first(where: isExecutable)
    }

    public static func availability(keychain: KeychainStore = KeychainStore()) -> ClaudeAvailability {
        let path = detectCLIPath()
        return ClaudeAvailability(
            isCLIAvailable: path != nil,
            cliPath: path,
            hasAPIKey: keychain.containsAPIKey
        )
    }

    private static func isExecutableFile(_ path: String) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory)
            && !isDirectory.boolValue
            && FileManager.default.isExecutableFile(atPath: path)
    }

    // MARK: - Organizing

    /// Proposes a plan that contains every item exactly once. Nothing is moved.
    /// - Parameter language: Language of the proposal and of any error details.
    /// - Throws: ``ClaudeOrganizerError``, or `CancellationError` if the task is cancelled.
    public func buildPlan(
        for items: [SillitaItem],
        destinationRoot: URL,
        backend: ClaudeBackend,
        model: String,
        userInstruction: String? = nil,
        apiKeyOverride: String? = nil,
        language: ResolvedLanguage = .current
    ) async throws -> OrganizationPlan {
        guard !items.isEmpty else { throw ClaudeOrganizerError.emptyItems }
        let prompt = try ClaudePromptBuilder.buildPrompt(
            for: items, userInstruction: userInstruction, language: language)

        let response = switch backend {
        case .cli: try await askCLI(prompt: prompt, model: model, language: language)
        case .api: try await askAPI(
            prompt: prompt, model: model, apiKeyOverride: apiKeyOverride, language: language)
        }
        return try ClaudeResponseParser.parse(
            response, items: items, destinationRoot: destinationRoot, language: language)
    }

    /// Checks that the backend is usable and returns a confirmation to show the user.
    public func testConnection(
        backend: ClaudeBackend,
        model: String,
        apiKeyOverride: String? = nil,
        language: ResolvedLanguage = .current
    ) async throws -> String {
        switch backend {
        case .cli:
            // Does not contact Claude, so it is fast and free.
            let output = try await launchCLI(["--version"], timeout: Self.testTimeout, language: language)
            try Self.checkExitCode(output, language: language)
            guard let version = output.stdout.firstMatch(of: /\d+(\.\d+)+/) else {
                return language.text("Claude CLI ready", "Claude CLI listo")
            }
            return language.text(
                "Claude CLI ready (v\(version.output.0))", "Claude CLI listo (v\(version.output.0))")
        case .api:
            let client = try apiClient(override: apiKeyOverride, language: language)
            let model = await Self.apiModel(model)
            _ = try await client.send(
                prompt: language.text("Reply with just OK", "Responde solo OK"),
                model: model, maxTokens: 16, timeout: Self.testTimeout)
            return language.text("Connected to Anthropic (\(model))", "Conectado a Anthropic (\(model))")
        }
    }

    // MARK: - CLI

    private func askCLI(prompt: String, model: String, language: ResolvedLanguage) async throws -> String {
        var arguments = ["-p", prompt, "--output-format", "json"]
        if let model = await Self.cliModel(model) {
            arguments += ["--model", model]
        }

        // File names are untrusted text, so Claude gets no tools to act on them.
        let isolation = ["--tools", "", "--strict-mcp-config", "--no-session-persistence"]
        var output = try await launchCLI(
            arguments + isolation, timeout: Self.requestTimeout, language: language)
        if output.exitCode != 0, output.stderr.contains("unknown option") {
            // Older CLI versions can only deny tools by name.
            let denied = ["--disallowedTools", "Bash,Read,Edit,Write,Glob,Grep,LS,Task,WebFetch,WebSearch"]
            output = try await launchCLI(
                arguments + denied, timeout: Self.requestTimeout, language: language)
        }
        try Self.checkExitCode(output, language: language)
        return output.stdout
    }

    private func launchCLI(
        _ arguments: [String], timeout: TimeInterval, language: ResolvedLanguage
    ) async throws -> CLIOutput {
        guard let path = cliPath() else { throw ClaudeOrganizerError.cliNotFound }
        return try await runCLI(CLIInvocation(
            executablePath: path,
            arguments: arguments,
            environment: Self.cliEnvironment(cliPath: path, base: ProcessInfo.processInfo.environment),
            timeout: timeout,
            language: language
        ))
    }

    private static func checkExitCode(_ output: CLIOutput, language: ResolvedLanguage) throws {
        guard output.exitCode != 0 else { return }
        let stderr = output.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        // With JSON output, errors such as a missing login are reported on stdout.
        let detail = stderr.isEmpty
            ? CLIEnvelope(output.stdout, language: language)?.result ?? output.stdout : stderr
        let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        throw ClaudeOrganizerError.processFailed(
            output.exitCode,
            trimmed.isEmpty ? language.text("no details", "sin detalles") : String(trimmed.prefix(500)))
    }

    /// Apps opened from Finder get a minimal `PATH` that lacks `node`, which some installs need.
    static func cliEnvironment(cliPath: String, base: [String: String]) -> [String: String] {
        var environment = base
        // Set when Sillita is itself launched from Claude Code.
        environment["CLAUDECODE"] = nil
        environment["CLAUDE_CODE_ENTRYPOINT"] = nil

        let inherited = (base["PATH"] ?? "").split(separator: ":").map(String.init)
        let directories = [(cliPath as NSString).deletingLastPathComponent] + inherited
            + ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]
        var seen = Set<String>()
        environment["PATH"] = directories.filter { seen.insert($0).inserted }.joined(separator: ":")
        return environment
    }

    // MARK: - API

    private func askAPI(
        prompt: String, model: String, apiKeyOverride: String?, language: ResolvedLanguage
    ) async throws -> String {
        let client = try apiClient(override: apiKeyOverride, language: language)
        let response = try await client.send(
            prompt: prompt,
            model: await Self.apiModel(model),
            maxTokens: Self.maxTokens,
            timeout: Self.requestTimeout
        )
        switch response.stopReason {
        case "max_tokens":
            throw ClaudeOrganizerError.invalidResponse(language.text(
                "the answer was cut off because it was too long; try with fewer files",
                "la respuesta se cortó por ser demasiado larga; prueba con menos archivos"))
        case "refusal":
            throw ClaudeOrganizerError.invalidResponse(
                language.text("Claude declined the request", "Claude rechazó la solicitud"))
        default:
            return response.text
        }
    }

    private func apiClient(override: String?, language: ResolvedLanguage) throws -> AnthropicClient {
        // The Keychain is only consulted when there is no usable override.
        guard let key = Self.nonBlank(override) ?? Self.nonBlank(keychain.loadAPIKey()) else {
            throw ClaudeOrganizerError.missingAPIKey
        }
        return AnthropicClient(session: session, apiKey: key, language: language)
    }

    // MARK: - Models

    /// `nil` lets the CLI use its own configured model.
    private static func cliModel(_ model: String) async -> String? {
        let appDefault = await SillitaSettings.defaultClaudeModel
        guard let model = explicitModel(model), model != appDefault else { return nil }
        return model
    }

    private static func apiModel(_ model: String) async -> String {
        if let model = explicitModel(model) { return model }
        return await SillitaSettings.defaultClaudeModel
    }

    private static func explicitModel(_ model: String) -> String? {
        nonBlank(model).flatMap { $0.lowercased() == "default" ? nil : $0 }
    }

    private static func nonBlank(_ text: String?) -> String? {
        let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }
}
