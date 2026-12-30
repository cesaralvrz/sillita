import Foundation
import Testing
@testable import SillitaAI

@Suite struct ProcessRunnerTests {
    private func shell(_ script: String, timeout: TimeInterval = 20) async throws -> CLIOutput {
        try await ProcessRunner.run(CLIInvocation(
            executablePath: "/bin/sh", arguments: ["-c", script],
            environment: ["PATH": "/usr/bin:/bin", "SALUDO": "hola"], timeout: timeout))
    }

    @Test func capturesOutputAndExitCode() async throws {
        let output = try await shell("echo $SALUDO; echo mal >&2; exit 7")
        #expect(output == CLIOutput(exitCode: 7, stdout: "hola\n", stderr: "mal\n"))
    }

    @Test func doesNotDeadlockOnLargeOutput() async throws {
        let output = try await shell("head -c 500000 /dev/zero >&2; head -c 500000 /dev/zero")
        #expect(output.stdout.utf8.count == 500_000)
        #expect(output.stderr.utf8.count == 500_000)
    }

    @Test func doesNotWaitForStandardInputOrBackgroundChildren() async throws {
        let start = ContinuousClock.now
        #expect(try await shell("cat; sleep 15 & echo fin").stdout == "fin\n")
        #expect(ContinuousClock.now - start < .seconds(10))
    }

    @Test func stopsOnTimeout() async {
        await #expect {
            try await shell("exec sleep 15", timeout: 0.2)
        } throws: { error in
            if case ClaudeOrganizerError.processFailed(ProcessRunner.timeoutExitCode, _) = error { true } else { false }
        }
    }

    @Test func stopsOnCancellation() async throws {
        let task = Task { try await shell("exec sleep 15") }
        try await Task.sleep(for: .milliseconds(200))
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }

        let early = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await shell("exec sleep 15")
        }
        await #expect(throws: CancellationError.self) { try await early.value }
    }

    @Test func reportsLaunchFailure() async {
        await #expect(throws: ClaudeOrganizerError.self) {
            try await ProcessRunner.run(CLIInvocation(
                executablePath: "/no/existe", arguments: [], environment: [:], timeout: 5))
        }
    }
}
