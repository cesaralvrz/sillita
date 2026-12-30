import Foundation
@testable import SillitaCore

/// Temporary sandbox with its own Desktop, chair and destination. Deleted on release.
@MainActor
final class Sandbox {
    nonisolated let root: URL
    let desktop: URL
    let storage: URL
    let metadata: URL
    let destination: URL

    init() throws {
        root = FileManager.default.temporaryDirectory
            .appending(path: "SillitaTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        desktop = root.appending(path: "Desktop", directoryHint: .isDirectory)
        storage = root.appending(path: "Support/Chair", directoryHint: .isDirectory)
        metadata = root.appending(path: "Support/metadata.json")
        destination = root.appending(path: "Organized", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: desktop, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    func makeManager() -> ChairStorageManager {
        ChairStorageManager(
            storageDirectory: storage, metadataFileURL: metadata, desktopDirectory: desktop)
    }

    @discardableResult
    func file(_ name: String, _ contents: String = "x", in directory: URL? = nil) throws -> URL {
        let url = (directory ?? desktop).appending(path: name)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(contents.utf8).write(to: url)
        return url
    }

    func text(_ url: URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }

    func names(in directory: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []).sorted()
    }
}

func makeItem(_ name: String, category: FileCategory? = nil, size: Int64 = 1) -> SillitaItem {
    let url = URL(filePath: "/tmp/\(name)")
    return SillitaItem(
        url: url, name: name, fileSize: size, dateAdded: .now, dateModified: .now,
        isDirectory: false, category: category ?? .categorize(url: url, isDirectory: false))
}
