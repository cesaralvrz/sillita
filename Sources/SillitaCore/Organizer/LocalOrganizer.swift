import Foundation

/// Offline organizer that groups items by ``FileCategory``.
public struct LocalOrganizer: Sendable {
    public init() {}

    /// Builds one group per category present, largest first and `.other` always last.
    /// - Parameter language: Language of the folder names and the summary.
    public static func buildPlan(
        for items: [SillitaItem],
        destinationRoot: URL,
        language: ResolvedLanguage = .current
    ) -> OrganizationPlan {
        let byCategory = Dictionary(grouping: items, by: \.category)
        // Filtering `allCases` gives ties a deterministic order (Swift's sort is stable).
        let categories = FileCategory.allCases
            .filter { byCategory[$0] != nil }
            .sorted { lhs, rhs in
                if (lhs == .other) != (rhs == .other) { return rhs == .other }
                return byCategory[lhs, default: []].count > byCategory[rhs, default: []].count
            }
        let groups = categories.map {
            OrganizationGroup(folderName: $0.displayName(for: language), items: byCategory[$0, default: []])
        }
        return OrganizationPlan(
            groups: groups,
            summary: summary(itemCount: items.count, folderCount: groups.count, language: language),
            source: .local,
            destinationRoot: destinationRoot
        )
    }

    private static func summary(itemCount: Int, folderCount: Int, language: ResolvedLanguage) -> String? {
        guard itemCount > 0 else { return nil }
        let items = itemCount == 1
            ? language.text("1 item", "1 elemento")
            : language.text("\(itemCount) items", "\(itemCount) elementos")
        let folders = folderCount == 1
            ? language.text("1 folder", "1 carpeta")
            : language.text("\(folderCount) folders", "\(folderCount) carpetas")
        return language.text("\(items) in \(folders)", "\(items) en \(folders)")
    }
}
