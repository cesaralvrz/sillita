import Foundation

/// Offline organizer that groups items by ``FileCategory``.
public struct LocalOrganizer: Sendable {
    public init() {}

    /// Builds one group per category present, largest first and "Otros" always last.
    public static func buildPlan(for items: [SillitaItem], destinationRoot: URL) -> OrganizationPlan {
        let byCategory = Dictionary(grouping: items, by: \.category)
        // Filtering `allCases` gives ties a deterministic order (Swift's sort is stable).
        let categories = FileCategory.allCases
            .filter { byCategory[$0] != nil }
            .sorted { lhs, rhs in
                if (lhs == .other) != (rhs == .other) { return rhs == .other }
                return byCategory[lhs, default: []].count > byCategory[rhs, default: []].count
            }
        let groups = categories.map {
            OrganizationGroup(folderName: $0.displayName, items: byCategory[$0, default: []])
        }
        return OrganizationPlan(
            groups: groups,
            summary: summary(itemCount: items.count, folderCount: groups.count),
            source: .local,
            destinationRoot: destinationRoot
        )
    }

    private static func summary(itemCount: Int, folderCount: Int) -> String? {
        guard itemCount > 0 else { return nil }
        let items = itemCount == 1 ? "1 elemento" : "\(itemCount) elementos"
        let folders = folderCount == 1 ? "1 carpeta" : "\(folderCount) carpetas"
        return "\(items) en \(folders)"
    }
}
