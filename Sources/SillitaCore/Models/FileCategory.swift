import Foundation
import UniformTypeIdentifiers

/// Broad kind of a file, used for icons and for local organization.
public enum FileCategory: String, CaseIterable, Codable, Identifiable, Sendable, LocalizedNaming {
    case screenshots, images, documents, videos, audio, folders, archives, code, other

    public var id: String { rawValue }

    /// Also used as the destination folder name.
    public func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .screenshots: language.text("Screenshots", "Capturas")
        case .images: language.text("Images", "Imágenes")
        case .documents: language.text("Documents", "Documentos")
        case .videos: language.text("Videos", "Vídeos")
        case .audio: "Audio"
        case .folders: language.text("Folders", "Carpetas")
        case .archives: language.text("Archives", "Comprimidos")
        case .code: language.text("Code", "Código")
        case .other: language.text("Other", "Otros")
        }
    }

    /// SF Symbol representing the category.
    public var symbolName: String {
        switch self {
        case .screenshots: "camera.viewfinder"
        case .images: "photo"
        case .documents: "doc.text"
        case .videos: "film"
        case .audio: "music.note"
        case .folders: "folder"
        case .archives: "archivebox"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .other: "tray"
        }
    }

    /// Classifies a file by name and extension, without touching the disk.
    ///
    /// Directories are `.folders`, except well-known packages that users perceive as
    /// files (a Pages document, an Xcode project, an application…).
    public static func categorize(url: URL, isDirectory: Bool) -> FileCategory {
        let ext = url.pathExtension.lowercased()

        if isDirectory {
            return packageCategories[ext] ?? .folders
        }

        if isScreenshotName(url.lastPathComponent), ext == "pdf" || imageExtensions.contains(ext) {
            return .screenshots
        }
        if imageExtensions.contains(ext) { return .images }
        if documentExtensions.contains(ext) { return .documents }
        if videoExtensions.contains(ext) { return .videos }
        if audioExtensions.contains(ext) { return .audio }
        if archiveExtensions.contains(ext) { return .archives }
        if codeExtensions.contains(ext) { return .code }
        return systemCategory(forExtension: ext)
    }

    // MARK: - Rules

    private static func isScreenshotName(_ name: String) -> Bool {
        let name = name.lowercased()
        return screenshotPrefixes.contains { name.hasPrefix($0) }
    }

    /// Asks the system about extensions missing from the lists below.
    private static func systemCategory(forExtension ext: String) -> FileCategory {
        guard !ext.isEmpty, let type = UTType(filenameExtension: ext) else { return .other }
        if type.conforms(to: .image) { return .images }
        if type.conforms(to: .audio) { return .audio }
        if type.conforms(to: .audiovisualContent) { return .videos }
        if type.conforms(to: .archive) || type.conforms(to: .diskImage) { return .archives }
        if type.conforms(to: .sourceCode) { return .code }
        if type.conforms(to: .text) || type.conforms(to: .compositeContent) { return .documents }
        return .other
    }

    private static let screenshotPrefixes = [
        "captura de pantalla", "captura 202", "screenshot", "screen shot",
    ]
    private static let packageCategories: [String: FileCategory] = [
        "pages": .documents, "numbers": .documents, "key": .documents, "rtfd": .documents,
        "xcodeproj": .code, "xcworkspace": .code, "playground": .code,
        "app": .other,
    ]
    private static let imageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "gif", "heic", "heif", "webp", "tiff", "tif", "bmp", "svg", "avif",
        "ico", "icns", "raw", "cr2", "cr3", "nef", "arw", "dng", "psd", "ai", "sketch", "fig",
    ]
    private static let documentExtensions: Set<String> = [
        "pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "pages", "numbers", "key", "txt", "rtf",
        "md", "markdown", "csv", "tsv", "odt", "ods", "odp", "epub", "tex",
    ]
    private static let videoExtensions: Set<String> = [
        "mp4", "mov", "m4v", "avi", "mkv", "webm", "wmv", "flv", "mpg", "mpeg", "3gp",
    ]
    private static let audioExtensions: Set<String> = [
        "mp3", "wav", "m4a", "aac", "flac", "aiff", "aif", "ogg", "opus", "wma", "mid", "midi",
    ]
    private static let archiveExtensions: Set<String> = [
        "zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz", "zst", "dmg", "pkg", "iso", "xip",
    ]
    private static let codeExtensions: Set<String> = [
        "swift", "js", "mjs", "jsx", "ts", "tsx", "py", "rb", "go", "rs", "java", "kt", "c", "h",
        "cpp", "hpp", "m", "mm", "cs", "php", "html", "htm", "css", "scss", "json", "yaml", "yml",
        "toml", "xml", "plist", "sh", "zsh", "bash", "sql", "vue", "svelte", "lua", "dart", "ipynb",
    ]
}
