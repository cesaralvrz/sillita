import Foundation
import SillitaCore

struct CLIInvocation: Sendable, Equatable {
    var executablePath: String
    var arguments: [String]
    var environment: [String: String]
    var timeout: TimeInterval
    /// Language of the error messages.
    var language = ResolvedLanguage.current
}

struct CLIOutput: Sendable, Equatable {
    var exitCode: Int32
    var stdout: String
    var stderr: String
}

/// Runs a command-line tool. Replaced in tests.
typealias CLIRunner = @Sendable (CLIInvocation) async throws -> CLIOutput

enum ProcessRunner {
    /// Exit code reported on timeout, as in `timeout(1)`.
    static let timeoutExitCode: Int32 = 124

    /// Runs the process without blocking any thread while it works.
    ///
    /// The process is stopped if the task is cancelled or the timeout expires.
    static func run(_ invocation: CLIInvocation) async throws -> CLIOutput {
        let execution = ProcessExecution(invocation)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { execution.start($0) }
        } onCancel: {
            execution.stop(throwing: CancellationError())
        }
    }
}

/// One process launch. `@unchecked` because all mutable state is confined to `queue`.
private final class ProcessExecution: @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.sillita.claude-cli")
    private let invocation: CLIInvocation
    private let process = Process()
    private let stdoutPipe = Pipe()
    private let stderrPipe = Pipe()

    private var continuation: CheckedContinuation<CLIOutput, any Error>?
    private var stopError: (any Error)?
    private var stdout = Data()
    private var stderr = Data()
    private var openStreams = 2
    private var exitCode: Int32?

    init(_ invocation: CLIInvocation) {
        self.invocation = invocation
    }

    func start(_ continuation: CheckedContinuation<CLIOutput, any Error>) {
        queue.async { self.launch(continuation) }
    }

    func stop(throwing error: any Error) {
        queue.async {
            guard self.stopError == nil else { return }
            self.stopError = error
            guard self.continuation != nil else { return }
            self.process.terminate()
            self.queue.asyncAfter(deadline: .now() + 2) {
                if self.process.isRunning { kill(self.process.processIdentifier, SIGKILL) }
            }
            self.finish(.failure(error))
        }
    }

    // MARK: - On `queue`

    private func launch(_ continuation: CheckedContinuation<CLIOutput, any Error>) {
        if let stopError {
            continuation.resume(throwing: stopError)
            return
        }
        self.continuation = continuation

        process.executableURL = URL(filePath: invocation.executablePath)
        process.arguments = invocation.arguments
        process.environment = invocation.environment
        // Neutral folder: the CLI must not pick up project files or settings.
        process.currentDirectoryURL = FileManager.default.temporaryDirectory
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe
        // Drained as they fill, so that a chatty process never blocks on a full pipe.
        drain(stdoutPipe) { $0.stdout.append($1) }
        drain(stderrPipe) { $0.stderr.append($1) }
        process.terminationHandler = { process in
            let code = process.terminationStatus
            self.queue.async {
                self.exitCode = code
                self.finishIfDone()
                // A surviving grandchild may keep the pipes open; do not wait for it.
                self.queue.asyncAfter(deadline: .now() + 1) { self.finishWithOutput() }
            }
        }

        do {
            try process.run()
        } catch {
            finish(.failure(ClaudeOrganizerError.processFailed(127, error.localizedDescription)))
            return
        }
        let timeout = invocation.timeout
        let timeoutMessage = invocation.language.text(
            "no response after \(Int(timeout)) seconds", "no respondió en \(Int(timeout)) segundos")
        queue.asyncAfter(deadline: .now() + timeout) { [weak self] in
            self?.stop(throwing: ClaudeOrganizerError.processFailed(
                ProcessRunner.timeoutExitCode, timeoutMessage))
        }
    }

    private func drain(_ pipe: Pipe, append: @escaping @Sendable (ProcessExecution, Data) -> Void) {
        pipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil }
            self.queue.async {
                if data.isEmpty {
                    self.openStreams -= 1
                    self.finishIfDone()
                } else {
                    append(self, data)
                }
            }
        }
    }

    private func finishIfDone() {
        if openStreams == 0 { finishWithOutput() }
    }

    private func finishWithOutput() {
        guard let exitCode else { return }
        finish(.success(CLIOutput(
            exitCode: exitCode,
            stdout: String(decoding: stdout, as: UTF8.self),
            stderr: String(decoding: stderr, as: UTF8.self)
        )))
    }

    private func finish(_ result: Result<CLIOutput, any Error>) {
        guard let continuation else { return }
        self.continuation = nil
        // Break the reference cycles through the handlers.
        process.terminationHandler = nil
        stdoutPipe.fileHandleForReading.readabilityHandler = nil
        stderrPipe.fileHandleForReading.readabilityHandler = nil
        continuation.resume(with: result)
    }
}
