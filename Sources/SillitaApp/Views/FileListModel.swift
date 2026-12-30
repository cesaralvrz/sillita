import AppKit
import Observation
import SillitaCore

enum FileSortOrder: String, CaseIterable, Identifiable, LocalizedNaming {
    case recent, name, size, kind

    var id: String { rawValue }

    func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .recent: language.text("Recent", "Recientes")
        case .name: language.text("Name", "Nombre")
        case .size: language.text("Size", "Tamaño")
        case .kind: language.text("Kind", "Tipo")
        }
    }
}

/// Filter, order and selection of the file list. Kept outside the view so keyboard shortcuts
/// and Quick Look can use it.
@MainActor
@Observable
final class FileListModel {
    var searchText = ""
    var category: FileCategory?
    var sortOrder: FileSortOrder = .recent
    var selection: Set<UUID> = []
    /// Last item clicked, from which Shift extends the selection.
    @ObservationIgnored private var anchor: UUID?

    /// `items` must come sorted by most recent first, as the storage manager keeps them.
    func visible(_ items: [SillitaItem], language: ResolvedLanguage) -> [SillitaItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        let filtered = items.filter {
            (category == nil || $0.category == category)
                && (query.isEmpty || $0.name.localizedStandardContains(query))
        }
        func byName(_ a: SillitaItem, _ b: SillitaItem) -> Bool {
            a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
        switch sortOrder {
        case .recent: return filtered
        case .name: return filtered.sorted(by: byName)
        case .size: return filtered.sorted { $0.fileSize > $1.fileSize }
        case .kind:
            return filtered.sorted {
                $0.category == $1.category
                    ? byName($0, $1)
                    : $0.category.displayName(for: language)
                        .localizedStandardCompare($1.category.displayName(for: language)) == .orderedAscending
            }
        }
    }

    func toggle(_ id: UUID) {
        selection.formSymmetricDifference([id])
        anchor = id
    }

    func click(_ id: UUID, in visible: [SillitaItem], modifiers: NSEvent.ModifierFlags) {
        if modifiers.contains(.command) {
            toggle(id)
        } else if modifiers.contains(.shift),
                  let start = visible.firstIndex(where: { $0.id == anchor }),
                  let end = visible.firstIndex(where: { $0.id == id }) {
            selection = Set(visible[min(start, end)...max(start, end)].map(\.id))
        } else {
            selection = [id]
            anchor = id
        }
    }

    func move(by offset: Int, in visible: [SillitaItem]) {
        guard !visible.isEmpty else { return }
        let current = visible.firstIndex { $0.id == anchor && selection.contains($0.id) }
        let next = current.map { min(max($0 + offset, 0), visible.count - 1) }
            ?? (offset > 0 ? 0 : visible.count - 1)
        selection = [visible[next].id]
        anchor = visible[next].id
    }
}

extension AppState {
    var visibleFiles: [SillitaItem] { fileList.visible(storage.items, language: language) }
    /// Selected files the user can currently see, in list order.
    var selectedFiles: [SillitaItem] { visibleFiles.filter { fileList.selection.contains($0.id) } }

    func moveFileSelection(by offset: Int) { fileList.move(by: offset, in: visibleFiles) }
}
