import SillitaCore
import SwiftUI

struct FileListView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var model = state.fileList
        let visible = state.visibleFiles
        let selected = state.selectedFiles

        VStack(spacing: 0) {
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass").foregroundStyle(SillitaTheme.secondaryInk)
                    TextField(state.text("Search files...", "Buscar archivos..."), text: $model.searchText)
                    if !model.searchText.isEmpty {
                        Button { model.searchText = "" } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.plain)
                            .foregroundStyle(SillitaTheme.secondaryInk)
                            .accessibilityLabel(state.text("Clear search", "Borrar búsqueda"))
                    }
                }
                .warmField()
                sortMenu(selection: $model.sortOrder)
            }
            .padding(.horizontal, SillitaTheme.gutter)
            .padding(.top, 4)

            categoryChips

            if visible.isEmpty {
                emptyState
            } else {
                selectionHeader(visible: visible, selected: selected)
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(visible) { FileRow(item: $0) }
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 12)
                    }
                    .onChange(of: model.selection) { _, selection in
                        if selection.count == 1, let id = selection.first { proxy.scrollTo(id) }
                    }
                }
            }
            if !selected.isEmpty { actionBar(selected, visibleCount: visible.count) }
        }
        .onChange(of: selected.map(\.url)) { _, urls in state.quickLook.update(urls) }
        .onChange(of: state.storage.items.map(\.id)) { _, ids in
            model.selection.formIntersection(ids)
            if let category = model.category, !state.storage.items.contains(where: { $0.category == category }) {
                model.category = nil
            }
        }
    }

    private func sortMenu(selection: Binding<FileSortOrder>) -> some View {
        Menu {
            Picker(state.text("Sort by", "Ordenar por"), selection: selection) {
                ForEach(FileSortOrder.allCases) { Text($0.displayName(for: state.language)).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            Label(selection.wrappedValue.displayName(for: state.language), systemImage: "arrow.up.arrow.down")
                .font(.system(size: 12, weight: .medium))
        }
        .menuStyle(.borderlessButton)
        .tint(SillitaTheme.accentInk)
        .fixedSize()
        .help(state.text("Sort", "Ordenar"))
    }

    private var categoryChips: some View {
        let counts = Dictionary(grouping: state.storage.items, by: \.category).mapValues(\.count)
        return ScrollView(.horizontal) {
            HStack(spacing: 6) {
                chip(state.text("All", "Todas"), count: state.storage.items.count, category: nil)
                ForEach(FileCategory.allCases.filter { counts[$0] != nil }) {
                    chip($0.displayName(for: state.language), count: counts[$0, default: 0], category: $0)
                }
            }
            .padding(.horizontal, SillitaTheme.gutter)
            .padding(.vertical, 10)
        }
        .scrollIndicators(.never)
    }

    private func chip(_ title: String, count: Int, category: FileCategory?) -> some View {
        let isActive = state.fileList.category == category
        return Button { state.fileList.category = category } label: {
            HStack(spacing: 5) {
                Text(title)
                Text(count, format: .number).opacity(0.7)
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(isActive ? SillitaTheme.onPrimary : SillitaTheme.ink)
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(isActive ? SillitaTheme.primaryFill : SillitaTheme.surface, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private func selectionHeader(visible: [SillitaItem], selected: [SillitaItem]) -> some View {
        let visibleIDs = Set(visible.map(\.id))
        let selectedVisibleCount = visibleIDs.intersection(state.fileList.selection).count
        let allSelected = !visible.isEmpty && selectedVisibleCount == visible.count

        return HStack(spacing: 8) {
            Button {
                if allSelected {
                    state.fileList.selection.subtract(visibleIDs)
                } else {
                    state.fileList.selection.formUnion(visibleIDs)
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: allSelected ? "checkmark.circle.fill" : (selectedVisibleCount > 0 ? "minus.circle.fill" : "circle"))
                        .font(.system(size: 14))
                        .foregroundStyle(selectedVisibleCount > 0 ? SillitaTheme.accent : SillitaTheme.controlOutline)
                    Text(allSelected
                        ? state.text("Deselect all", "Deseleccionar todo")
                        : state.text("Select all", "Seleccionar todo"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(SillitaTheme.ink)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(fileCount(visible.count, state.language))
                .font(.system(size: 11.5))
                .foregroundStyle(SillitaTheme.secondaryInk)
        }
        .padding(.horizontal, SillitaTheme.gutter)
        .padding(.bottom, 6)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            if state.storage.items.isEmpty {
                Text(state.text("Your chair is empty", "Tu silla está vacía")).font(SillitaTheme.title)
                Text(state.text(
                    "Drag files here or collect the Desktop.", "Arrastra archivos aquí o recoge el Escritorio."))
                    .foregroundStyle(SillitaTheme.secondaryInk)
                Button(state.text("Collect Desktop", "Recoger escritorio")) { state.sweepDesktop() }
                    .buttonStyle(.sillitaPrimary)
                    .controlSize(.small)
                    .padding(.top, 4)
            } else {
                Text(state.text("No results", "Sin resultados")).font(SillitaTheme.title)
                Text(state.text("Try another name or category.", "Prueba con otro nombre o categoría."))
                    .foregroundStyle(SillitaTheme.secondaryInk)
            }
        }
        .font(SillitaTheme.body)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func actionBar(_ selected: [SillitaItem], visibleCount: Int) -> some View {
        VStack(spacing: 9) {
            HStack {
                Text(selected.count == 1
                    ? state.text("1 selected", "1 seleccionado")
                    : state.text("\(selected.count) selected", "\(selected.count) seleccionados"))
                    .foregroundStyle(SillitaTheme.secondaryInk)
                Spacer()
                if selected.count < visibleCount {
                    Button(state.text("Select all", "Seleccionar todo")) {
                        state.fileList.selection.formUnion(state.visibleFiles.map(\.id))
                    }
                    .buttonStyle(.sillitaLink)
                }
                Button(state.text("Clear", "Quitar")) { state.fileList.selection = [] }
                    .buttonStyle(.sillitaLink)
            }
            .font(.system(size: 12))
            HStack(spacing: 8) {
                Button { state.quickLook.show(selected.map(\.url)) } label: {
                    Label(state.text("Quick Look", "Vista rápida"), systemImage: "eye")
                }
                Button { state.revealInFinder(selected) } label: {
                    Label("Finder", systemImage: "folder")
                }
                Button { state.restore(selected) } label: {
                    Label(state.text(
                        "Desktop", "Escritorio"), systemImage: "arrow.uturn.backward")
                }
                Button { state.trash(selected) } label: {
                    Label(state.text("Trash", "Papelera"), systemImage: "trash")
                        .foregroundStyle(SillitaTheme.failure)
                }
            }
            .buttonStyle(.sillitaSecondary)
            .controlSize(.small)
        }
        .padding(.horizontal, SillitaTheme.gutter)
        .padding(.vertical, 11)
        .background(SillitaTheme.surface)
        .overlay(alignment: .top) { SillitaTheme.hairline.frame(height: 1) }
    }
}

private struct FileRow: View {
    let item: SillitaItem
    @Environment(AppState.self) private var state
    @State private var isHovered = false

    var body: some View {
        let isSelected = state.fileList.selection.contains(item.id)
        HStack(spacing: 10) {
            Button { state.fileList.toggle(item.id) } label: {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 15))
                    .foregroundStyle(isSelected ? SillitaTheme.accent : SillitaTheme.controlOutline)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isSelected ? state.text(
                "Remove from selection", "Quitar de la selección") : state.text("Select", "Seleccionar"))

            FileIcon(item: item, size: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(SillitaTheme.bodyMedium)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(item.formattedSize(for: state.language))
                    .font(SillitaTheme.caption)
                    .foregroundStyle(SillitaTheme.secondaryInk)
            }
            Spacer(minLength: 4)
            if isHovered { hoverButtons } else { categoryPill }
        }
        .padding(.horizontal, 8)
        .frame(height: 50)
        .background(background(isSelected: isSelected), in: .rect(cornerRadius: 10))
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .onTapGesture { click() }
        .onDrag {
            state.beganDraggingOut(item)
            return NSItemProvider(contentsOf: item.url) ?? NSItemProvider()
        }
        .contextMenu { menu(isSelected: isSelected) }
        .help(help)
    }

    private var help: String {
        guard let path = item.originalPath else { return item.name }
        let origin = (path as NSString).abbreviatingWithTildeInPath
        return state.text("Came from \(origin)", "Venía de \(origin)")
    }

    private func background(isSelected: Bool) -> Color {
        if isSelected { return SillitaTheme.rowSelection }
        return isHovered ? SillitaTheme.rowHover : .clear
    }

    private func click() {
        // Leave the search field so Space and the arrow keys reach the list.
        NSApp.keyWindow?.makeFirstResponder(nil)
        if NSApp.currentEvent?.clickCount == 2 {
            state.openFile(item)
        } else {
            state.fileList.click(item.id, in: state.visibleFiles, modifiers: NSEvent.modifierFlags)
        }
    }

    private func quickLook() {
        NSApp.keyWindow?.makeFirstResponder(nil)
        state.fileList.click(item.id, in: [], modifiers: [])
        state.quickLook.show([item.url])
    }

    private var categoryPill: some View {
        Label(item.category.displayName(for: state.language), systemImage: item.category.symbolName)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(SillitaTheme.secondaryInk)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(SillitaTheme.surface, in: .capsule)
            .fixedSize()
    }

    private var hoverButtons: some View {
        HStack(spacing: 1) {
            iconButton("eye", state.text("Quick Look", "Vista rápida")) { quickLook() }
            iconButton("folder", state.text("Show in Finder", "Mostrar en Finder")) { state.revealInFinder([item]) }
            iconButton("arrow.uturn.backward", state.text(
                "Return to Desktop", "Devolver al escritorio")) { state.restore([item]) }
            iconButton("trash", state.text("Move to Trash", "Mover a la papelera")) { state.trash([item]) }
        }
        .buttonStyle(.sillitaIcon(size: 26))
    }

    private func iconButton(_ symbol: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol) }
            .help(title)
            .accessibilityLabel(title)
    }

    @ViewBuilder private func menu(isSelected: Bool) -> some View {
        // As in Finder, acting on a selected row acts on the whole selection.
        let targets = isSelected ? state.selectedFiles : [item]
        Button(state.text("Quick Look", "Vista rápida")) { state.quickLook.show(targets.map(\.url)) }
        Button(state.text("Open", "Abrir")) { targets.forEach(state.openFile) }
        Button(state.text("Show in Finder", "Mostrar en Finder")) { state.revealInFinder(targets) }
        Divider()
        Button(state.text("Return to Desktop", "Devolver al escritorio")) { state.restore(targets) }
        Button(state.text("Move to Trash", "Mover a la papelera"), role: .destructive) { state.trash(targets) }
    }
}
