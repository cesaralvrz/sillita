import AppKit
import SillitaCore

/// Loads the bundled illustrations.
///
/// `Bundle.module` traps when its bundle is missing, and it does not look inside
/// `Contents/Resources` of a packaged `.app`. This looks in every sensible place instead.
@MainActor
enum AssetLoader {
    private static var cache: [String: NSImage] = [:]

    private static let bundles: [Bundle] = {
        let name = "Sillita_SillitaApp.bundle"
        let directories = [
            Bundle.main.resourceURL,
            Bundle.main.bundleURL,
            Bundle.main.executableURL?.resolvingSymlinksInPath().deletingLastPathComponent(),
        ]
        return directories.compactMap { $0.flatMap { Bundle(url: $0.appending(path: name)) } } + [.main]
    }()

    static func image(named name: String) -> NSImage? {
        if let cached = cache[name] { return cached }
        for bundle in bundles {
            if let url = bundle.url(forResource: name, withExtension: "png"), let image = NSImage(contentsOf: url) {
                cache[name] = image
                return image
            }
        }
        return nil
    }

    /// Falls back to the classic illustration, and then to a symbol, when the skin's one is missing.
    static func chair(_ stage: ChairStage, skin: ChairSkin = .classic) -> NSImage {
        image(named: stage.assetName(for: skin))
            ?? image(named: stage.assetName(for: .classic))
            ?? symbol("chair.lounge.fill", fallback: "chair.fill")
    }

    static func symbol(_ name: String, fallback: String) -> NSImage {
        NSImage(systemSymbolName: name, accessibilityDescription: "Sillita")
            ?? NSImage(systemSymbolName: fallback, accessibilityDescription: "Sillita")
            ?? NSImage()
    }
}
