import Foundation
import Testing
@testable import SillitaCore

@MainActor
@Suite struct DesktopWatcherTests {
    private final class Log {
        var names: [String] = []
    }

    private let box: Sandbox
    private let log = Log()
    private let watcher: DesktopWatcher

    init() throws {
        box = try Sandbox()
        let log = log
        watcher = DesktopWatcher(desktopURL: box.desktop, debounceInterval: 0.2) {
            log.names += $0.map(\.lastPathComponent)
        }
    }

    private func waitForNames(_ count: Int) async throws {
        for _ in 0..<100 where log.names.count < count {
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    private func settle() async throws { try await Task.sleep(for: .milliseconds(800)) }

    @Test func reportsOnlyNewCompleteFilesOnce() async throws {
        try box.file("viejo.txt")
        watcher.start()
        #expect(watcher.isWatching)
        for name in ["nuevo.txt", ".oculto", "bajando.crdownload"] { try box.file(name) }
        try await waitForNames(1)
        try await settle()
        #expect(log.names == ["nuevo.txt"])

        // The finished download gets its final name.
        try FileManager.default.moveItem(
            at: box.desktop.appending(path: "bajando.crdownload"),
            to: box.desktop.appending(path: "bajado.zip"))
        try await waitForNames(2)
        #expect(log.names == ["nuevo.txt", "bajado.zip"])
        watcher.stop()
    }

    @Test func waitsWhileFileGrows() async throws {
        watcher.start()
        let url = try box.file("grande.bin")
        let handle = try FileHandle(forWritingTo: url)
        for _ in 0..<12 {
            try handle.seekToEnd()
            try handle.write(contentsOf: Data("más".utf8))
            #expect(log.names.isEmpty)
            try await Task.sleep(for: .milliseconds(50))
        }
        try handle.close()
        try await waitForNames(1)
        #expect(log.names == ["grande.bin"])
        watcher.stop()
    }

    @Test func ignoresRenamesAcknowledgedFilesAndStop() async throws {
        let old = try box.file("viejo.txt")
        watcher.start()
        try FileManager.default.moveItem(at: old, to: box.desktop.appending(path: "renombrado.txt"))
        try box.file("restaurado.txt")
        watcher.acknowledgeCurrentContents()
        try await settle()
        #expect(log.names.isEmpty)

        watcher.stop()
        #expect(!watcher.isWatching)
        try box.file("tarde.txt")
        try await settle()
        #expect(log.names.isEmpty)
    }

    @Test func missingFolderDoesNotWatch() {
        let watcher = DesktopWatcher(desktopURL: box.root.appending(path: "nada")) { _ in }
        watcher.start()
        #expect(!watcher.isWatching)
    }
}
