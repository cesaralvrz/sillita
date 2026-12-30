import Foundation

/// File system helpers shared by the storage manager and the desktop watcher.
enum FileSystemSupport {
    private static let temporaryExtensions: Set<String> = ["download", "crdownload", "part", "tmp"]

    static var desktopDirectory: URL {
        URL.homeDirectory.appending(path: "Desktop", directoryHint: .isDirectory)
    }

    /// Dotfiles (`.DS_Store`, `.localized`…) and Finder's custom folder icon file.
    static func isHiddenName(_ name: String) -> Bool {
        name.hasPrefix(".") || name == "Icon\r"
    }

    /// Hidden files, incomplete downloads and Office lock files.
    static func isIgnoredName(_ name: String) -> Bool {
        isHiddenName(name)
            || name.hasPrefix("~$")
            || temporaryExtensions.contains((name as NSString).pathExtension.lowercased())
    }

    /// Whether something exists at `url`, including broken symbolic links.
    static func exists(_ url: URL) -> Bool {
        (try? FileManager.default.attributesOfItem(atPath: url.path)) != nil
    }

    static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
    }

    /// Path with the parent's symbolic links resolved. The item itself is not followed.
    static func canonicalPath(_ url: URL) -> String {
        let url = url.standardizedFileURL
        return url.deletingLastPathComponent().resolvingSymlinksInPath()
            .appending(component: url.lastPathComponent).path
    }

    /// Whether `path` is `directory` or something below it. Both must be canonical.
    static func path(_ path: String, isWithin directory: String) -> Bool {
        path == directory || path.hasPrefix(directory.hasSuffix("/") ? directory : directory + "/")
    }

    /// A free URL for `name` in `directory`: `name.ext`, `name (2).ext`, `name (3).ext`…
    ///
    /// - Parameter splitsExtension: Pass `false` for plain folders, whose dots are not extensions.
    static func uniqueURL(
        for name: String, in directory: URL, isDirectory: Bool, splitsExtension: Bool
    ) -> URL {
        let hint: URL.DirectoryHint = isDirectory ? .isDirectory : .notDirectory
        let ext = splitsExtension ? (name as NSString).pathExtension : ""
        let base = ext.isEmpty ? name : (name as NSString).deletingPathExtension

        var candidate = directory.appending(component: name, directoryHint: hint)
        var index = 2
        while exists(candidate) {
            let suffix = ext.isEmpty ? "" : ".\(ext)"
            candidate = directory.appending(component: "\(base) (\(index))\(suffix)", directoryHint: hint)
            index += 1
        }
        return candidate
    }

    /// Bytes used by a file, or by everything inside a folder.
    static func size(of url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .fileSizeKey]
        guard let values = try? url.resourceValues(forKeys: keys) else { return 0 }
        guard values.isDirectory == true else { return Int64(values.fileSize ?? 0) }

        let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys))
        var total: Int64 = 0
        while let child = enumerator?.nextObject() as? URL {
            total += Int64((try? child.resourceValues(forKeys: keys))?.fileSize ?? 0)
        }
        return total
    }

    /// Number of non-hidden direct children.
    static func childCount(of directory: URL) -> Int {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return names.count { !isHiddenName($0) }
    }

    /// Turns an arbitrary (possibly AI-generated) label into one safe folder name.
    static func sanitizedFolderName(_ name: String, language: ResolvedLanguage = .current) -> String {
        let forbidden = CharacterSet(charactersIn: "/:").union(.controlCharacters)
        let cleaned = name.components(separatedBy: forbidden).joined(separator: "-")
        let trimmed = cleaned.trimmingCharacters(in: CharacterSet(charactersIn: ".-").union(.whitespaces))
        return trimmed.isEmpty ? FileCategory.other.displayName(for: language) : String(trimmed.prefix(80))
    }

    /// Deletes `directory` only if nothing but `.DS_Store` is left inside.
    static func removeIfEmpty(_ directory: URL) {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: directory.path),
              names.allSatisfy({ $0 == ".DS_Store" }) else { return }
        unlink(directory.appending(component: ".DS_Store").path)
        // rmdir refuses non-empty directories, so a file arriving right now is safe.
        rmdir(directory.path)
    }
}
