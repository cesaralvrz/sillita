import Foundation

/// Who proposed an ``OrganizationPlan``.
public enum PlanSource: String, Codable, Sendable {
    case local, claude
}

/// A proposed destination folder and the items that would go in it.
public struct OrganizationGroup: Identifiable, Hashable, Sendable {
    public let id: UUID
    /// A single folder name, not a path. It is sanitized when the plan runs.
    public var folderName: String
    /// Optional explanation to show the user.
    public var reason: String?
    public var items: [SillitaItem]
    /// Disabled groups stay on the chair.
    public var isEnabled: Bool

    public init(
        id: UUID = UUID(),
        folderName: String,
        reason: String? = nil,
        items: [SillitaItem],
        isEnabled: Bool = true
    ) {
        self.id = id
        self.folderName = folderName
        self.reason = reason
        self.items = items
        self.isEnabled = isEnabled
    }
}

/// A proposal the user can review and edit before anything moves.
public struct OrganizationPlan: Identifiable, Sendable {
    public let id: UUID
    public var groups: [OrganizationGroup]
    public var summary: String?
    public var source: PlanSource
    /// Folder in which the group folders are created.
    public var destinationRoot: URL

    public init(
        id: UUID = UUID(),
        groups: [OrganizationGroup],
        summary: String? = nil,
        source: PlanSource,
        destinationRoot: URL
    ) {
        self.id = id
        self.groups = groups
        self.summary = summary
        self.source = source
        self.destinationRoot = destinationRoot
    }
}

/// What actually happened when a plan ran. Keep it to offer an undo.
public struct OrganizationResult: Sendable {
    public var movedCount: Int
    /// Group folders that did not exist before.
    public var createdFolders: [URL]
    /// Spanish, user-presentable messages, one per item or folder that failed.
    public var errors: [String]
    /// Chair location → final location of every moved item.
    public var movedPairs: [(from: URL, to: URL)]

    public init(
        movedCount: Int,
        createdFolders: [URL],
        errors: [String],
        movedPairs: [(from: URL, to: URL)]
    ) {
        self.movedCount = movedCount
        self.createdFolders = createdFolders
        self.errors = errors
        self.movedPairs = movedPairs
    }
}
