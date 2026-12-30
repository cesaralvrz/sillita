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
                    TextField("Buscar archivos...", text: $model.searchText)
                    if !model.searchText.isEmpty {
                        Button { model.searchText = "" } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.plain)
                            .foregroundStyle(SillitaTheme.secondaryInk)
                            .accessibilityLabel("Borrar búsqueda")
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
            if !selected.isEmpty { actionBar(selected) }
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
            Picker("Ordenar por", selection: selection) {
                ForEach(FileSortOrder.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            Label(selection.wrappedValue.title, systemImage: "arrow.up.arrow.down")
                .font(.system(size: 12, weight: .medium))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Ordenar")
    }

    private var categoryChips: some View {
        let counts = Dictionary(grouping: state.storage.items, by: \.category).mapValues(\.count)
        return ScrollView(.horizontal) {
            HStack(spacing: 6) {
                chip("Todas", count: state.storage.items.count, category: nil)
                ForEach(FileCategory.allCases.filter { counts[$0] != nil }) {
                    chip($0.displayName, count: counts[$0, default: 0], category: $0)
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
                Text(count, format: .number).opacity(0.6)
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(isActive ? SillitaTheme.background : SillitaTheme.ink)
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(isActive ? SillitaTheme.ink : SillitaTheme.surface, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            if state.storage.items.isEmpty {
                Text("Tu silla está vacía").font(SillitaTheme.title)
                Text("Arrastra archivos aquí o recoge el Escritorio.")
                    .foregroundStyle(SillitaTheme.secondaryInk)
                Button("Recoger escritorio ahora") { state.sweepDesktop() }
                    .buttonStyle(.sillitaLink)
            } else {
                Text("Sin resultados").font(SillitaTheme.title)
                Text("Prueba con otro nombre o categoría.")
                    .foregroundStyle(SillitaTheme.secondaryInk)
            }
        }
        .font(SillitaTheme.body)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func actionBar(_ selected: [SillitaItem]) -> some View {
        VStack(spacing: 9) {
            HStack {
                Text(selected.count == 1 ? "1 seleccionado" : "\(selected.count) seleccionados")
                    .foregroundStyle(SillitaTheme.secondaryInk)
                Spacer()
                Button("Quitar selección") { state.fileList.selection = [] }
                    .buttonStyle(.sillitaLink)
            }
            .font(.system(size: 12))
            HStack(spacing: 8) {
                Button { state.quickLook.show(selected.map(\.url)) } label: {
                    Label("Vista rápida", systemImage: "eye")
                }
                Button { state.restore(selected) } label: {
                    Label("Devolver al escritorio", systemImage: "arrow.uturn.backward")
                }
                Button { state.trash(selected) } label: {
                    Label("Papelera", systemImage: "trash")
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
                    .foregroundStyle(isSelected ? SillitaTheme.accent : SillitaTheme.buttonBorder)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isSelected ? "Quitar de la selección" : "Seleccionar")

            FileIcon(item: item, size: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(SillitaTheme.bodyMedium)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(item.formattedSize)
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
        .help(item.originalPath.map { "Venía de \(($0 as NSString).abbreviatingWithTildeInPath)" } ?? item.name)
    }

    private func background(isSelected: Bool) -> Color {
        if isSelected { return SillitaTheme.accent.opacity(0.16) }
        return isHovered ? SillitaTheme.surface.opacity(0.7) : .clear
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
        Label(item.category.displayName, systemImage: item.category.symbolName)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(SillitaTheme.secondaryInk)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(SillitaTheme.surface, in: .capsule)
            .fixedSize()
    }

    private var hoverButtons: some View {
        HStack(spacing: 1) {
            iconButton("eye", "Vista rápida") { quickLook() }
            iconButton("folder", "Mostrar en Finder") { state.revealInFinder([item]) }
            iconButton("arrow.uturn.backward", "Devolver al escritorio") { state.restore([item]) }
            iconButton("trash", "Mover a la papelera") { state.trash([item]) }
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
        Button("Vista rápida") { state.quickLook.show(targets.map(\.url)) }
        Button("Abrir") { targets.forEach(state.openFile) }
        Button("Mostrar en Finder") { state.revealInFinder(targets) }
        Divider()
        Button("Devolver al escritorio") { state.restore(targets) }
        Button("Mover a la papelera", role: .destructive) { state.trash(targets) }
    }
}
