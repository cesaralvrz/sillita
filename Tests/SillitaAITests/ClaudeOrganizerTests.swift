import Foundation
import SillitaCore
import Testing
@testable import SillitaAI

private let planJSON = #"{"summary": "Listo", "groups": [{"folderName": "Todo", "itemIndices": [1, 2]}]}"#
private let items = [makeItem("a.txt"), makeItem("b.txt")]

@Suite struct ClaudeOrganizerCLITests {
    private let success = CLIOutput(
        exitCode: 0, stdout: jsonString(["type": "result", "result": planJSON]), stderr: "")

    private func organizer(_ cli: MockCLI, path: String? = "/opt/test/claude") -> ClaudeOrganizer {
        ClaudeOrganizer(
            session: MockURLProtocol.session, keychain: emptyKeychain(), cliPath: { path }, runCLI: cli.run)
    }

    private func buildPlan(_ cli: MockCLI, model: String = "", items: [SillitaItem] = items) async throws
        -> OrganizationPlan {
        try await organizer(cli).buildPlan(
            for: items, destinationRoot: testRoot, backend: .cli, model: model, userInstruction: "Por cliente")
    }

    @Test func buildsPlan() async throws {
        let cli = MockCLI(success)
        let plan = try await buildPlan(cli, model: "opus")

        #expect(plan.groups.map(\.folderName) == ["Todo"])
        #expect(plan.groups[0].items == items)
        #expect(plan.source == .claude)
        let call = try #require(cli.calls.first)
        #expect(cli.calls.count == 1)
        #expect(call.executablePath == "/opt/test/claude")
        #expect(call.arguments[0] == "-p")
        #expect(call.arguments[1].contains("Por cliente"))
        #expect(Array(call.arguments[2...5]) == ["--output-format", "json", "--model", "opus"])
        #expect(call.arguments.contains("--tools"))
        #expect(call.environment["PATH"]?.hasPrefix("/opt/test:") == true)
    }

    @Test func omitsDefaultModel() async throws {
        for model in ["", "  ", "default", await SillitaSettings.defaultClaudeModel] {
            let cli = MockCLI(success)
            _ = try await buildPlan(cli, model: model)
            #expect(cli.calls.first?.arguments.contains("--model") == false)
        }
    }

    @Test func retriesWithoutFlagsUnknownToOldVersions() async throws {
        let cli = MockCLI(
            CLIOutput(exitCode: 1, stdout: "", stderr: "error: unknown option '--tools'"), success)
        #expect(try await buildPlan(cli).groups.count == 1)
        #expect(cli.calls.count == 2)
        #expect(cli.calls[1].arguments.contains("--disallowedTools"))
        #expect(!cli.calls[1].arguments.contains("--tools"))
    }

    @Test(arguments: [
        CLIOutput(exitCode: 3, stdout: "", stderr: "Not logged in\n"),
        CLIOutput(exitCode: 3, stdout: #"{"is_error": true, "result": "Not logged in"}"#, stderr: ""),
    ])
    func reportsNonZeroExit(output: CLIOutput) async {
        await #expect {
            try await buildPlan(MockCLI(output))
        } throws: { error in
            if case ClaudeOrganizerError.processFailed(3, "Not logged in") = error { true } else { false }
        }
    }

    @Test func usesTheGivenLanguage() async throws {
        let cli = MockCLI(CLIOutput(
            exitCode: 0, stdout: #"{"groups": [{"folderName": "A", "itemIndices": [1]}]}"#, stderr: ""))
        for (language, prompt, fallback) in [
            (ResolvedLanguage.english, "You are an assistant", "Other"), (.spanish, "Eres un asistente", "Otros"),
        ] {
            let plan = try await organizer(cli).buildPlan(
                for: items, destinationRoot: testRoot, backend: .cli, model: "", language: language)
            #expect(plan.groups.map(\.folderName) == ["A", fallback])
            #expect(cli.calls.last?.arguments[1].hasPrefix(prompt) == true)
            #expect(cli.calls.last?.language == language)
        }
    }

    @Test func rejectsEmptyItemsWithoutLaunching() async {
        let cli = MockCLI(success)
        await #expect {
            try await buildPlan(cli, items: [])
        } throws: { if case ClaudeOrganizerError.emptyItems = $0 { true } else { false } }
        #expect(cli.calls.isEmpty)
    }

    @Test func reportsMissingCLI() async {
        let organizer = organizer(MockCLI(success), path: nil)
        await #expect {
            try await organizer.testConnection(backend: .cli, model: "")
        } throws: { if case ClaudeOrganizerError.cliNotFound = $0 { true } else { false } }
    }

    @Test func testConnectionOnlyAsksForTheVersion() async throws {
        let cli = MockCLI(CLIOutput(exitCode: 0, stdout: "2.1.352 (Claude Code)\n", stderr: ""))
        let organizer = organizer(cli)
        let spanish = try await organizer.testConnection(backend: .cli, model: "opus", language: .spanish)
        #expect(spanish == "Claude CLI listo (v2.1.352)")
        let english = try await organizer.testConnection(backend: .cli, model: "opus", language: .english)
        #expect(english == "Claude CLI ready (v2.1.352)")
        #expect(cli.calls.map(\.arguments) == [["--version"], ["--version"]])
    }

    @Test func detectsPathInOrder() {
        func detect(_ installed: Set<String>, path: String? = nil) -> String? {
            ClaudeOrganizer.detectCLIPath(
                homeDirectory: "/Users/x", searchPath: path, isExecutable: installed.contains)
        }
        #expect(detect(["/Users/x/.local/bin/claude", "/usr/local/bin/claude"]) == "/usr/local/bin/claude")
        #expect(detect(["/Users/x/.claude/local/claude"]) == "/Users/x/.claude/local/claude")
        #expect(detect(["/custom/claude", "bin/claude"], path: "bin:/custom") == "/custom/claude")
        #expect(detect([], path: "/usr/bin") == nil)
    }

    @Test func environmentHasUsablePath() {
        let environment = ClaudeOrganizer.cliEnvironment(
            cliPath: "/a/claude", base: ["PATH": "/usr/bin:/b", "CLAUDECODE": "1", "HOME": "/h"])
        #expect(environment["PATH"] == "/a:/usr/bin:/b:/opt/homebrew/bin:/usr/local/bin:/bin:/usr/sbin:/sbin")
        #expect(environment["CLAUDECODE"] == nil)
        #expect(environment["HOME"] == "/h")
    }
}

@Suite struct ClaudeOrganizerAPITests {
    private let organizer = ClaudeOrganizer(
        session: MockURLProtocol.session, keychain: emptyKeychain(), cliPath: { nil })

    private func message(_ text: String, stopReason: String = "end_turn") -> String {
        jsonString([
            "content": [["type": "thinking", "thinking": ""], ["type": "text", "text": text]],
            "stop_reason": stopReason,
        ] as [String: Any])
    }

    private func buildPlan(key: String?) async throws -> OrganizationPlan {
        try await organizer.buildPlan(
            for: items, destinationRoot: testRoot, backend: .api, model: "claude-test", apiKeyOverride: key)
    }

    @Test func buildsPlan() async throws {
        let key = MockURLProtocol.register(.init(body: message(planJSON)))
        let plan = try await buildPlan(key: " \(key)\n")
        #expect(plan.groups.map(\.folderName) == ["Todo"])
        #expect(plan.summary == "Listo")

        let (request, body) = try #require(MockURLProtocol.request(for: key))
        #expect(request.url?.absoluteString == "https://api.anthropic.com/v1/messages")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "anthropic-version") == "2023-06-01")
        #expect(request.value(forHTTPHeaderField: "content-type") == "application/json")
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["model"] as? String == "claude-test")
        #expect(json["max_tokens"] as? Int == 4096)
        let messages = try #require(json["messages"] as? [[String: String]])
        #expect(messages.count == 1)
        #expect(messages[0]["role"] == "user")
        #expect(messages[0]["content"]?.contains("a.txt") == true)
    }

    @Test(arguments: [nil, "", "  \n"])
    func requiresAPIKey(key: String?) async {
        await #expect {
            try await buildPlan(key: key)
        } throws: { if case ClaudeOrganizerError.missingAPIKey = $0 { true } else { false } }
    }

    @Test(arguments: [
        (MockURLProtocol.Stub(status: 401), "401"),
        (MockURLProtocol.Stub(status: 404), "claude-test"),
        (MockURLProtocol.Stub(status: 400, body: #"{"error": {"message": "bad field"}}"#), "bad field (400)"),
        (MockURLProtocol.Stub(status: 529), "529"),
        (MockURLProtocol.Stub(error: URLError(.notConnectedToInternet)), ""),
    ])
    func reportsNetworkErrors(stub: MockURLProtocol.Stub, expected: String) async {
        let key = MockURLProtocol.register(stub)
        func isExpected(_ error: any Error) -> Bool {
            guard case ClaudeOrganizerError.networkError(let detail) = error else { return false }
            return (expected.isEmpty || detail.contains(expected)) && !detail.contains(key)
        }
        await #expect { try await buildPlan(key: key) } throws: { isExpected($0) }
        await #expect {
            try await organizer.testConnection(backend: .api, model: "claude-test", apiKeyOverride: key)
        } throws: { isExpected($0) }
    }

    @Test(arguments: ["max_tokens", "refusal"])
    func rejectsIncompleteAnswers(stopReason: String) async {
        let key = MockURLProtocol.register(.init(body: message(planJSON, stopReason: stopReason)))
        await #expect {
            try await buildPlan(key: key)
        } throws: { if case ClaudeOrganizerError.invalidResponse = $0 { true } else { false } }
    }

    @Test(arguments: [
        (ResolvedLanguage.english, "Connected to Anthropic (claude-test)", "Reply with just OK"),
        (.spanish, "Conectado a Anthropic (claude-test)", "Responde solo OK"),
    ])
    func testConnectionSendsShortPing(language: ResolvedLanguage, expected: String, ping: String) async throws {
        // A ping may be cut short; reaching the model is what matters.
        let key = MockURLProtocol.register(.init(body: message("OK", stopReason: "max_tokens")))
        let result = try await organizer.testConnection(
            backend: .api, model: "claude-test", apiKeyOverride: key, language: language)
        #expect(result == expected)
        let body = try #require(MockURLProtocol.request(for: key)?.body)
        #expect(String(decoding: body, as: UTF8.self).contains(ping))
    }

    @Test(arguments: [
        (ResolvedLanguage.english, "Couldn't connect to Anthropic: the API key is invalid or was revoked (401)"),
        (.spanish, "Error de conexión con Anthropic: la API Key no es válida o fue revocada (401)"),
    ])
    func localizesErrors(language: ResolvedLanguage, expected: String) async {
        let key = MockURLProtocol.register(.init(status: 401))
        await #expect {
            try await organizer.testConnection(
                backend: .api, model: "claude-test", apiKeyOverride: key, language: language)
        } throws: { $0.localizedDescription(for: language) == expected }
    }
}
