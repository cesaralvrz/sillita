import AppKit
import QuickLookThumbnailing
import SillitaCore
import SwiftUI

/// Finder icon of a file, replaced by a thumbnail for images and videos once it is ready.
struct FileIcon: View {
    let item: SillitaItem
    let size: CGFloat
    @State private var thumbnail: CGImage?

    var body: some View {
        Group {
            if let thumbnail {
                Image(decorative: thumbnail, scale: 2)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: 4))
                    .shadow(color: .black.opacity(0.15), radius: 1, y: 0.5)
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path))
                    .resizable()
                    .scaledToFit()
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .task(id: item.url) {
            thumbnail = nil
            guard [.images, .screenshots, .videos].contains(item.category) else { return }
            thumbnail = await Self.thumbnail(for: item.url, size: size)
        }
    }

    private nonisolated static func thumbnail(for url: URL, size: CGFloat) async -> CGImage? {
        let request = QLThumbnailGenerator.Request(
            fileAt: url, size: CGSize(width: size, height: size), scale: 2,
            representationTypes: .thumbnail)
        return await withCheckedContinuation { continuation in
            QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { representation, _ in
                continuation.resume(returning: representation?.cgImage)
            }
        }
    }
}
