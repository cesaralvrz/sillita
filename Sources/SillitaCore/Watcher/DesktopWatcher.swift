import Foundation

/// Watches a folder (the Desktop by default) and reports files that arrive after ``start()``.
///
/// A file is reported once, when its name is not that of a temporary file and its size has
/// been stable for the debounce interval. Renaming a file that was already there does not
/// count as an arrival.
@MainActor
public final class DesktopWatcher {
    public let desktopURL: URL
    public private(set) var isWatching = false
    /// Called with the new files once they are complete.
    public var onNewFiles: @MainActor ([URL]) -> Void

    private let debounceInterval: TimeInterval
    private var source: SourceToken?
    private var pollTask: Task<Void, Never>?
    /// Files already accounted for: name → inode.
    private var known: [String: UInt64] = [:]
    /// Arrivals waiting to become stable.
    private var pending: [String: PendingFile] = [:]

    private struct PendingFile {
        var size: Int64
        var modified: Date?
        var stableSince: ContinuousClock.Instant
    }

    /// Cancels the dispatch source (and so closes its descriptor) when released.
    private final class SourceToken {
        let source: any DispatchSourceFileSystemObject
        init(_ source: any DispatchSourceFileSystemObject) { self.source = source }
        deinit { source.cancel() }
    }

    /// - Parameters:
    ///   - desktopURL: Folder to watch. Defaults to `~/Desktop`.
    ///   - debounceInterval: Seconds a file must remain unchanged before being reported.
    public init(
        desktopURL: URL? = nil,
        debounceInterval: TimeInterval = 1.0,
        onNewFiles: @escaping @MainActor ([URL]) -> Void
    ) {
        self.desktopURL = desktopURL ?? FileSystemSupport.desktopDirectory
        self.debounceInterval = debounceInterval
        self.onNewFiles = onNewFiles
    }

    /// Starts watching. If the folder cannot be opened (for example, the user denied access
    /// to the Desktop), ``isWatching`` stays `false`.
    public func start() {
        guard !isWatching else { return }
        let descriptor = open(desktopURL.path, O_EVTONLY)
        guard descriptor >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor, eventMask: [.write, .delete, .rename], queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.handleEvent() }
        }
        source.setCancelHandler { close(descriptor) }
        self.source = SourceToken(source)
        source.resume()

        isWatching = true
        acknowledgeCurrentContents()
    }

    /// Stops watching and forgets files that were still being written.
    public func stop() {
        source = nil
        pollTask?.cancel()
        pollTask = nil
        pending = [:]
        known = [:]
        isWatching = false
    }

    /// Treats everything in the folder right now as already seen, except arrivals still pending.
    ///
    /// Call it right after putting files on the Desktop yourself (restoring from the chair),
    /// so they are not captured again.
    public func acknowledgeCurrentContents() {
        guard isWatching, let current = visibleFiles() else { return }
        known = current.filter { pending[$0.key] == nil }
    }

    // MARK: - Scanning

    private func handleEvent() {
        guard let events = source?.source.data else { return }
        if events.contains(.delete) || events.contains(.rename) {
            // The folder itself is gone; the descriptor no longer matches `desktopURL`.
            stop()
            return
        }
        scan()
        startPollingIfNeeded()
    }

    /// Folder events do not fire while a file grows, so pending files are polled.
    private func startPollingIfNeeded() {
        guard pollTask == nil, !pending.isEmpty else { return }
        let interval = Duration.seconds(debounceInterval)
        pollTask = Task { [weak self] in
            while true {
                try? await Task.sleep(for: interval)
                guard !Task.isCancelled, let self else { return }
                self.scan()
                if self.pending.isEmpty {
                    // `scan` may have run a callback that stopped and restarted the watcher.
                    if !Task.isCancelled { self.pollTask = nil }
                    return
                }
            }
        }
    }

    /// Updates `known` and `pending`, and reports the files that became stable.
    private func scan() {
        guard let current = visibleFiles() else { return }
        let knownInodes = Set(known.values)
        let now = ContinuousClock.now
        var ready: [URL] = []
        var stillKnown: [String: UInt64] = [:]
        var stillPending: [String: PendingFile] = [:]

        for (name, inode) in current {
            if known[name] != nil || knownInodes.contains(inode) {
                stillKnown[name] = inode
                continue
            }
            // Fresh URL each time: URL caches resource values.
            let url = desktopURL.appending(component: name)
            let size = FileSystemSupport.size(of: url)
            let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?
                .contentModificationDate

            if let previous = pending[name], previous.size == size, previous.modified == modified {
                if now - previous.stableSince >= .seconds(debounceInterval) {
                    ready.append(url)
                    stillKnown[name] = inode
                } else {
                    stillPending[name] = previous
                }
            } else {
                stillPending[name] = PendingFile(size: size, modified: modified, stableSince: now)
            }
        }

        known = stillKnown
        pending = stillPending
        if !ready.isEmpty {
            onNewFiles(ready.sorted { $0.lastPathComponent < $1.lastPathComponent })
        }
    }

    /// Name → inode of the non-hidden, non-temporary files, or `nil` if unreadable.
    ///
    /// Temporary files are left out on purpose: a download that was already in progress must
    /// look new when it is renamed to its final name.
    private func visibleFiles() -> [String: UInt64]? {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: desktopURL, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
        else { return nil }
        var files: [String: UInt64] = [:]
        for url in urls where !FileSystemSupport.isIgnoredName(url.lastPathComponent) {
            let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
            if let inode = attributes?[.systemFileNumber] as? UInt64 {
                files[url.lastPathComponent] = inode
            }
        }
        return files
    }
}
