import Foundation

/// A file or folder currently sitting on the chair.
public struct SillitaItem: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    /// Current location, inside the chair's storage directory.
    public var url: URL
    public var name: String
    /// Size in bytes. For folders, the sum of everything inside.
    public var fileSize: Int64
    /// Number of visible direct children. `nil` for files and packages such as `.app`.
    public var childCount: Int?
    /// When the item was put on the chair.
    public var dateAdded: Date
    public var dateModified: Date
    public var isDirectory: Bool
    public var category: FileCategory
    /// Where the item lived before, if known.
    public var originalPath: String?

    public init(
        id: UUID = UUID(),
        url: URL,
        name: String,
        fileSize: Int64,
        childCount: Int? = nil,
        dateAdded: Date,
        dateModified: Date,
        isDirectory: Bool,
        category: FileCategory,
        originalPath: String? = nil
    ) {
        self.id = id
        self.url = url
        self.name = name
        self.fileSize = fileSize
        self.childCount = childCount
        self.dateAdded = dateAdded
        self.dateModified = dateModified
        self.isDirectory = isDirectory
        self.category = category
        self.originalPath = originalPath
    }

    /// Size in ``ResolvedLanguage/current``.
    public var formattedSize: String { formattedSize(for: .current) }

    /// "3 items" for folders, a localized byte count for everything else.
    public func formattedSize(for language: ResolvedLanguage) -> String {
        guard let childCount else { return language.byteCount(fileSize) }
        return childCount == 1
            ? language.text("1 item", "1 archivo")
            : language.text("\(childCount) items", "\(childCount) archivos")
    }
}
