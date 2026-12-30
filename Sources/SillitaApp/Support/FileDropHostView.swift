import AppKit
import SwiftUI

/// Hosts SwiftUI content and accepts files dropped anywhere on it.
///
/// AppKit is used instead of `onDrop` because the drag source's allowed operations matter:
/// files from apps that only allow copying (Photos, for example) must never be moved.
class FileDropHostView: NSView {
    private let state: AppState
    var onTargetedChange: (Bool) -> Void = { _ in }

    init(state: AppState, content: some View) {
        self.state = state
        super.init(frame: .zero)
        let hosting = NSHostingView(rootView: content.environment(state))
        hosting.sizingOptions = []
        hosting.autoresizingMask = [.width, .height]
        addSubview(hosting)
        registerForDraggedTypes(
            [.fileURL] + NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) })
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    // MARK: - NSDraggingDestination

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let operation = operation(for: sender)
        onTargetedChange(operation != [])
        return operation
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation { operation(for: sender) }
    override func draggingExited(_ sender: (any NSDraggingInfo)?) { onTargetedChange(false) }
    override func draggingEnded(_ sender: any NSDraggingInfo) { onTargetedChange(false) }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        onTargetedChange(false)
        let urls = fileURLs(in: sender)
        if !urls.isEmpty {
            let moves = operation(for: sender) != .copy
            // Let the drag session finish before touching the files.
            Task { [state] in state.addFiles(urls, moveFiles: moves) }
            return true
        }
        let promises = promises(in: sender)
        promises.forEach(receive)
        return !promises.isEmpty
    }

    private func operation(for sender: any NSDraggingInfo) -> NSDragOperation {
        // Rows of our own list are already on the chair.
        guard sender.draggingSource == nil else { return [] }
        let mask = sender.draggingSourceOperationMask
        if !fileURLs(in: sender).isEmpty {
            if mask.contains(.move) { return .move }
            if mask.contains(.generic) { return .generic }
            return mask.contains(.copy) ? .copy : []
        }
        return promises(in: sender).isEmpty ? [] : .copy
    }

    private func fileURLs(in sender: any NSDraggingInfo) -> [URL] {
        let objects = sender.draggingPasteboard.readObjects(
            forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])
        return objects as? [URL] ?? []
    }

    // MARK: - File promises (images dragged from browsers, Mail attachments…)

    private func promises(in sender: any NSDraggingInfo) -> [NSFilePromiseReceiver] {
        let objects = sender.draggingPasteboard.readObjects(forClasses: [NSFilePromiseReceiver.self])
        return objects as? [NSFilePromiseReceiver] ?? []
    }

    private func receive(_ promise: NSFilePromiseReceiver) {
        let directory = URL.temporaryDirectory.appending(path: "Sillita-\(UUID().uuidString)")
        guard (try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)) != nil
        else { return }
        let state = state
        promise.receivePromisedFiles(atDestination: directory, operationQueue: .main) { url, error in
            let failure = error?.localizedDescription
            MainActor.assumeIsolated {
                if let failure {
                    state.showToast(state.text(
                        "Couldn't receive the file: \(failure)", "No se pudo recibir el archivo: \(failure)"))
                } else {
                    state.addFiles([url], canUndo: false)
                }
                // Only succeeds once empty. Its absence makes a later restore go to the Desktop.
                rmdir(directory.path)
            }
        }
    }
}
