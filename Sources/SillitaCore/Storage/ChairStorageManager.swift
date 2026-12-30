import Foundation
import Observation
import os

/// Errors thrown by ``ChairStorageManager``. Descriptions are user-presentable.
public enum ChairStorageError: MultilingualError, Sendable {
    /// Some items failed; the rest were processed. One message per failure.
    case partialFailure([String])
    /// The organization destination is inside the chair's own storage.
    case invalidDestination(URL)

    public func description(for language: ResolvedLanguage) -> String {
        switch self {
        case .partialFailure(let messages): messages.joined(separator: "\n")
        case .invalidDestination:
            language.text(
                "The destination folder can't be inside the chair.",
                "La carpeta de destino no puede estar dentro de la silla.")
        }
    }
}

/// Owns the files on the chair: a real folder on disk plus a small JSON metadata file
/// remembering where each item came from.
///
/// Nothing is ever overwritten: name clashes become `name (2).ext`. Batch operations keep
/// going when one item fails, and report the failures at the end, in the `language` given.
@MainActor
@Observable
public final class ChairStorageManager {
    /// `~/Library/Application Support/Sillita/Chair`
    public nonisolated static var defaultStorageDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Sillita/Chair", directoryHint: .isDirectory)
    }
    /// `~/Library/Application Support/Sillita/metadata.json`
    public nonisolated static var defaultMetadataFileURL: URL {
        URL.applicationSupportDirectory.appending(path: "Sillita/metadata.json", directoryHint: .notDirectory)
    }

    public let storageDirectory: URL
    public let metadataFileURL: URL
    /// Fallback for ``restoreToDesktop(_:)`` and default source of ``sweepDesktop(desktopURL:)``.
    public let desktopDirectory: URL

    /// Items on the chair, most recently added first.
    public private(set) var items: [SillitaItem] = []

    public var chairStage: ChairStage { ChairStage.stage(for: items.count) }

    /// Total size in bytes, including folder contents.
    public var totalSize: Int64 { items.reduce(0) { $0 + $1.fileSize } }

    private struct MetadataEntry: Codable {
        var id = UUID()
        var originalPath: String?
        var dateAdded: Date
    }

    /// Keyed by file name inside `storageDirectory`.
    @ObservationIgnored private var metadata: [String: MetadataEntry] = [:]
    /// Metadata of organized items keyed by final path, so an undo restores it intact.
    @ObservationIgnored private var organizedMetadata: [String: MetadataEntry] = [:]
    /// Replaceable so tests do not fill the user's Trash.
    @ObservationIgnored var trashFile: (URL) throws -> Void = {
        try FileManager.default.trashItem(at: $0, resultingItemURL: nil)
    }
    @ObservationIgnored private let fileManager = FileManager.default
    @ObservationIgnored private let logger = Logger(subsystem: "Sillita", category: "ChairStorage")

    /// Creates the storage directory if needed and loads its contents.
    public init(
        storageDirectory: URL = ChairStorageManager.defaultStorageDirectory,
        metadataFileURL: URL = ChairStorageManager.defaultMetadataFileURL,
        desktopDirectory: URL? = nil
    ) {
        self.storageDirectory = storageDirectory
        self.metadataFileURL = metadataFileURL
        self.desktopDirectory = desktopDirectory ?? FileSystemSupport.desktopDirectory
        loadItems()
    }

    // MARK: - Loading

    /// Rescans the storage directory and reconciles it with the saved metadata.
    ///
    /// Folder sizes are computed recursively, so avoid calling this in a tight loop.
    public func loadItems() {
        let names: [String]
        do {
            try fileManager.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
            names = try fileManager.contentsOfDirectory(atPath: storageDirectory.path)
        } catch {
            // Leave metadata alone: an unreadable folder is not an empty one.
            logger.error("Cannot read storage directory: \(error.localizedDescription)")
            return
        }

        let saved = readMetadata()
        metadata = [:]
        items = names.filter { !FileSystemSupport.isHiddenName($0) }.map { name in
            let entry = saved[name] ?? MetadataEntry(dateAdded: dateAddedOnDisk(name))
            metadata[name] = entry
            return makeItem(name: name, entry: entry)
        }
        sortItems()
        saveMetadata()
    }

    // MARK: - Adding

    /// Puts files on the chair and returns the items that were actually added.
    ///
    /// Missing files, hidden or temporary files, whole volumes, anything already on the chair
    /// and files that cannot be moved are skipped; compare counts to detect it.
    /// - Parameter moveFiles: `false` copies instead of moving.
    @discardableResult
    public func addItems(from urls: [URL], moveFiles: Bool = true) -> [SillitaItem] {
        var added: [SillitaItem] = []
        for url in urls where canAdd(url) {
            let destination = uniqueDestination(for: url, named: url.lastPathComponent, in: storageDirectory)
            do {
                try fileManager.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
                if moveFiles {
                    try fileManager.moveItem(at: url, to: destination)
                } else {
                    try fileManager.copyItem(at: url, to: destination)
                }
            } catch {
                logger.error("Cannot add item: \(error.localizedDescription)")
                continue
            }
            let entry = MetadataEntry(originalPath: url.standardizedFileURL.path, dateAdded: .now)
            added.append(register(name: destination.lastPathComponent, entry: entry))
        }
        if !added.isEmpty {
            sortItems()
            saveMetadata()
        }
        return added
    }

    /// Moves every visible, non-temporary file from the Desktop onto the chair.
    @discardableResult
    public func sweepDesktop(desktopURL: URL? = nil) -> [SillitaItem] {
        let contents = try? fileManager.contentsOfDirectory(
            at: desktopURL ?? desktopDirectory,
            includingPropertiesForKeys: nil,
            options: .skipsHiddenFiles
        )
        return addItems(from: contents ?? [])
    }

    // MARK: - Removing

    /// Moves items to the Trash.
    /// - Throws: ``ChairStorageError/partialFailure(_:)`` after trying every item.
    public func moveToTrash(_ itemsToDelete: [SillitaItem], language: ResolvedLanguage = .current) throws {
        try forEachCurrent(itemsToDelete, language: language) { item in
            try trashFile(item.url)
        }
    }

    /// Returns items to where they came from, or to the Desktop if that folder is gone.
    /// - Throws: ``ChairStorageError/partialFailure(_:)`` after trying every item.
    public func restoreToDesktop(_ itemsToRestore: [SillitaItem], language: ResolvedLanguage = .current) throws {
        try forEachCurrent(itemsToRestore, language: language) { item in
            let original = item.originalPath.map { URL(filePath: $0) }
            let directory = original.map { $0.deletingLastPathComponent() }
                .flatMap { isValidRestoreDirectory($0) ? $0 : nil } ?? desktopDirectory
            let name = original?.lastPathComponent ?? item.name
            try fileManager.moveItem(
                at: item.url, to: uniqueDestination(for: item.url, named: name, in: directory))
        }
    }

    // MARK: - Organizing

    /// Moves the items of every enabled group into `destinationRoot/<folderName>`.
    ///
    /// Individual failures are reported in ``OrganizationResult/errors``.
    /// - Throws: If the destination root is invalid or cannot be created.
    public func executeOrganizationPlan(
        _ plan: OrganizationPlan, language: ResolvedLanguage = .current
    ) throws -> OrganizationResult {
        guard !isInsideStorage(plan.destinationRoot) else {
            throw ChairStorageError.invalidDestination(plan.destinationRoot)
        }
        try fileManager.createDirectory(at: plan.destinationRoot, withIntermediateDirectories: true)

        var result = OrganizationResult(movedCount: 0, createdFolders: [], errors: [], movedPairs: [])
        for group in plan.groups where group.isEnabled && !group.items.isEmpty {
            let folder = plan.destinationRoot.appending(
                component: FileSystemSupport.sanitizedFolderName(group.folderName, language: language),
                directoryHint: .isDirectory)
            let isNew = !FileSystemSupport.exists(folder)
            do {
                try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
            } catch {
                result.errors.append("\(group.folderName): \(error.localizedDescription)")
                continue
            }

            let movedBefore = result.movedPairs.count
            result.errors += processCurrent(group.items, language: language) { item in
                let destination = uniqueDestination(for: item.url, named: item.name, in: folder)
                try fileManager.moveItem(at: item.url, to: destination)
                organizedMetadata[destination.path] = metadata[item.name]
                result.movedPairs.append((from: item.url, to: destination))
            }
            if isNew {
                if result.movedPairs.count > movedBefore {
                    result.createdFolders.append(folder)
                } else {
                    FileSystemSupport.removeIfEmpty(folder)
                }
            }
        }
        result.movedCount = result.movedPairs.count
        return result
    }

    /// Brings organized items back to the chair and removes the folders the plan created,
    /// if they end up empty. Files that are no longer where the plan left them are skipped.
    /// - Throws: ``ChairStorageError/partialFailure(_:)`` after trying every item.
    public func undoOrganization(_ result: OrganizationResult) throws {
        try fileManager.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
        var errors: [String] = []
        for pair in result.movedPairs where FileSystemSupport.exists(pair.to) {
            let destination = uniqueDestination(
                for: pair.to, named: pair.from.lastPathComponent, in: storageDirectory)
            do {
                try fileManager.moveItem(at: pair.to, to: destination)
                let entry = organizedMetadata.removeValue(forKey: pair.to.path)
                _ = register(
                    name: destination.lastPathComponent, entry: entry ?? MetadataEntry(dateAdded: .now))
            } catch {
                errors.append("\(pair.to.lastPathComponent): \(error.localizedDescription)")
            }
        }
        result.createdFolders.forEach(FileSystemSupport.removeIfEmpty)
        sortItems()
        saveMetadata()
        if !errors.isEmpty { throw ChairStorageError.partialFailure(errors) }
    }

    // MARK: - Batch helpers

    private func forEachCurrent(
        _ requested: [SillitaItem], language: ResolvedLanguage, perform: (SillitaItem) throws -> Void
    ) throws {
        let errors = processCurrent(requested, language: language, perform: perform)
        if !errors.isEmpty { throw ChairStorageError.partialFailure(errors) }
    }

    /// Runs `perform` on the chair's own copy of each requested item and takes it off the
    /// chair on success. Looking items up by id means a stale or foreign value can never
    /// touch a file outside the chair.
    private func processCurrent(
        _ requested: [SillitaItem], language: ResolvedLanguage, perform: (SillitaItem) throws -> Void
    ) -> [String] {
        var errors: [String] = []
        for request in requested {
            guard let item = items.first(where: { $0.id == request.id }) else {
                errors.append(language.text(
                    "\(request.name): no longer on the chair.", "\(request.name): ya no está en la silla."))
                continue
            }
            do {
                try perform(item)
                items.removeAll { $0.id == item.id }
                metadata[item.name] = nil
            } catch {
                errors.append("\(item.name): \(error.localizedDescription)")
            }
        }
        saveMetadata()
        return errors
    }

    // MARK: - Validation

    private var canonicalStoragePath: String {
        storageDirectory.standardizedFileURL.resolvingSymlinksInPath().path
    }

    private func isInsideStorage(_ url: URL) -> Bool {
        FileSystemSupport.path(FileSystemSupport.canonicalPath(url), isWithin: canonicalStoragePath)
    }

    private func canAdd(_ url: URL) -> Bool {
        guard url.isFileURL,
              !FileSystemSupport.isIgnoredName(url.lastPathComponent),
              FileSystemSupport.exists(url),
              (try? url.resourceValues(forKeys: [.isVolumeKey]))?.isVolume != true,
              !isInsideStorage(url) else { return false }
        // A folder that contains the chair cannot be put on it.
        return !FileSystemSupport.path(
            canonicalStoragePath, isWithin: FileSystemSupport.canonicalPath(url))
    }

    private func isValidRestoreDirectory(_ directory: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return fileManager.fileExists(atPath: directory.path, isDirectory: &isDirectory)
            && isDirectory.boolValue
            && !directory.pathComponents.contains(".Trash")
            && !isInsideStorage(directory)
    }

    // MARK: - Items

    private func uniqueDestination(for source: URL, named name: String, in directory: URL) -> URL {
        let isDirectory = FileSystemSupport.isDirectory(source)
        return FileSystemSupport.uniqueURL(
            for: name, in: directory, isDirectory: isDirectory,
            splitsExtension: !isDirectory || isPackage(source))
    }

    private func isPackage(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isPackageKey]))?.isPackage ?? false
    }

    private func register(name: String, entry: MetadataEntry) -> SillitaItem {
        metadata[name] = entry
        let item = makeItem(name: name, entry: entry)
        items.append(item)
        return item
    }

    private func makeItem(name: String, entry: MetadataEntry) -> SillitaItem {
        let probe = storageDirectory.appending(component: name, directoryHint: .notDirectory)
        let isDirectory = FileSystemSupport.isDirectory(probe)
        let url = isDirectory
            ? storageDirectory.appending(component: name, directoryHint: .isDirectory) : probe
        let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?
            .contentModificationDate
        return SillitaItem(
            id: entry.id,
            url: url,
            name: name,
            fileSize: FileSystemSupport.size(of: url),
            childCount: isDirectory && !isPackage(url) ? FileSystemSupport.childCount(of: url) : nil,
            dateAdded: entry.dateAdded,
            dateModified: modified ?? entry.dateAdded,
            isDirectory: isDirectory,
            category: FileCategory.categorize(url: url, isDirectory: isDirectory),
            originalPath: entry.originalPath
        )
    }

    /// Best guess for files placed in the storage folder by something other than Sillita.
    private func dateAddedOnDisk(_ name: String) -> Date {
        let url = storageDirectory.appending(component: name)
        return (try? url.resourceValues(forKeys: [.addedToDirectoryDateKey]))?.addedToDirectoryDate ?? .now
    }

    private func sortItems() {
        items.sort {
            $0.dateAdded == $1.dateAdded
                ? $0.name.localizedStandardCompare($1.name) == .orderedAscending
                : $0.dateAdded > $1.dateAdded
        }
    }

    // MARK: - Metadata

    private func readMetadata() -> [String: MetadataEntry] {
        guard let data = try? Data(contentsOf: metadataFileURL) else { return [:] }
        do {
            return try JSONDecoder().decode([String: MetadataEntry].self, from: data)
        } catch {
            logger.error("Ignoring unreadable metadata: \(error.localizedDescription)")
            return [:]
        }
    }

    private func saveMetadata() {
        do {
            try fileManager.createDirectory(
                at: metadataFileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(metadata).write(to: metadataFileURL, options: .atomic)
        } catch {
            logger.error("Cannot save metadata: \(error.localizedDescription)")
        }
    }
}
