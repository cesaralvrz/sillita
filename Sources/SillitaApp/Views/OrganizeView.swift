import SillitaAI
import SillitaCore
import SwiftUI

struct OrganizeView: View {
    private enum Mode: Hashable { case local, claude }

    @Environment(AppState.self) private var state
    @State private var mode = Mode.local
    @State private var plan: OrganizationPlan?
    @State private var instruction = ""
    @State private var claudeError: String?
    @State private var claudeTask: Task<Void, Never>?
    @State private var expanded: Set<UUID> = []

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(state.text("Tidy up ✨", "Recoger ✨")).font(SillitaTheme.headline)
                        Text(subtitle)
                            .font(SillitaTheme.body)
                            .foregroundStyle(SillitaTheme.secondaryInk)
                    }
                    if state.settings.claudeEnabled { modePicker }
                    if mode == .claude { claudeSection }
                    if plan != nil { groupList }
                }
                .padding(.horizontal, SillitaTheme.gutter)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            footer
        }
        .onAppear { useLocalPlan() }
        .onDisappear { claudeTask?.cancel() }
        .onChange(of: mode) { _, mode in
            if mode == .local { useLocalPlan() } else { plan = nil }
        }
        .onChange(of: state.settings.claudeEnabled) { _, enabled in
            if !enabled { useLocalPlan() }
        }
        .onChange(of: state.storage.items) { _, items in reconcile(with: items) }
    }

    private var subtitle: String {
        switch state.storage.items.count {
        case 0: state.text("There's nothing to organize right now.", "No hay nada que organizar ahora mismo.")
        case 1: state.text("Organize the file on the chair.", "Organiza el archivo de la silla.")
        case let count: state.text(
            "Organize the \(count) files on the chair.", "Organiza los \(count) archivos de la silla.")
        }
    }

    // MARK: - Claude

    private var modePicker: some View {
        Picker(state.text("Mode", "Modo"), selection: $mode) {
            Text(state.text("Quick (local)", "Rápida (local)")).tag(Mode.local)
            Text(state.text("With Claude ✨", "Con Claude ✨")).tag(Mode.claude)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    private var isGenerating: Bool { claudeTask != nil }

    private var claudeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField(
                state.text(
                    "Optional instruction (e.g. separate work from personal)",
                    "Instrucción opcional (ej: separa trabajo de personal)"),
                text: $instruction, axis: .vertical)
                .lineLimit(1...3)
                .warmField()
                .disabled(isGenerating)
            HStack(spacing: 10) {
                Button(plan == nil
                    ? state.text("Generate plan with Claude", "Generar plan con Claude")
                    : state.text("Generate again", "Volver a generar")
                ) { generateClaudePlan() }
                    .buttonStyle(.sillitaPrimary)
                    .controlSize(.small)
                    .disabled(isGenerating || state.storage.items.isEmpty)
                if isGenerating {
                    ProgressView().controlSize(.small)
                    Text(state.text("Claude is looking at the chair…", "Claude está mirando la silla…"))
                        .font(SillitaTheme.caption)
                        .foregroundStyle(SillitaTheme.secondaryInk)
                }
            }
            if let claudeError {
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(SillitaTheme.accent)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(claudeError).font(SillitaTheme.body).textSelection(.enabled)
                        Button(state.text(
                            "Use quick organization", "Usar organización rápida")) { mode = .local }.buttonStyle(.sillitaLink)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .warmCard()
            } else if plan == nil, !isGenerating {
                Text(state.text(
                    "Claude will receive the list of files on the chair. Nothing moves until you click “Organize”.",
                    "Claude recibirá la lista de archivos de la silla. Nada se mueve hasta que pulses «Organizar»."))
                    .font(SillitaTheme.caption)
                    .foregroundStyle(SillitaTheme.secondaryInk)
            }
            if let summary = plan?.summary {
                Text(summary).font(SillitaTheme.body).foregroundStyle(SillitaTheme.secondaryInk)
            }
        }
    }

    private func generateClaudePlan() {
        claudeError = nil
        plan = nil
        let settings = state.settings
        claudeTask = Task {
            do {
                let result = try await state.claudeOrganizer.buildPlan(
                    for: state.storage.items,
                    destinationRoot: settings.organizationDestinationURL,
                    backend: settings.claudeBackend,
                    model: settings.claudeModel,
                    userInstruction: instruction.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty,
                    language: state.language)
                guard !Task.isCancelled else { return }
                plan = result
                // The chair or the destination may have changed while waiting.
                plan?.destinationRoot = settings.organizationDestinationURL
                reconcile(with: state.storage.items)
            } catch {
                guard !Task.isCancelled else { return }
                claudeError = error.localizedDescription(for: state.language)
            }
            claudeTask = nil
        }
    }

    // MARK: - Plan

    private func useLocalPlan() {
        claudeTask?.cancel()
        claudeTask = nil
        claudeError = nil
        mode = .local
        plan = LocalOrganizer.buildPlan(
            for: state.storage.items,
            destinationRoot: state.settings.organizationDestinationURL,
            language: state.language)
    }

    /// Keeps the user's edits when items come and go while the plan is on screen.
    private func reconcile(with items: [SillitaItem]) {
        guard var updated = plan else { return }
        let present = Set(items.map(\.id))
        var planned: Set<UUID> = []
        for index in updated.groups.indices {
            updated.groups[index].items.removeAll { !present.contains($0.id) }
            planned.formUnion(updated.groups[index].items.map(\.id))
        }
        updated.groups.removeAll(where: \.items.isEmpty)
        // New arrivals only join local plans; Claude has not seen them, so they stay on the chair.
        if updated.source == .local {
            let new = items.filter { !planned.contains($0.id) }
            let additions = LocalOrganizer.buildPlan(
                for: new, destinationRoot: updated.destinationRoot, language: state.language)
            for group in additions.groups {
                if let index = updated.groups.firstIndex(where: { $0.folderName == group.folderName }) {
                    updated.groups[index].items += group.items
                } else {
                    updated.groups.append(group)
                }
            }
        }
        plan = updated
    }

    private var groups: Binding<[OrganizationGroup]> {
        Binding { plan?.groups ?? [] } set: { plan?.groups = $0 }
    }

    private var groupList: some View {
        VStack(spacing: 0) {
            ForEach(groups) { $group in
                if group.id != plan?.groups.first?.id {
                    SillitaTheme.hairline.frame(height: 1)
                }
                GroupRow(group: $group, isExpanded: expanded.contains(group.id)) {
                    expanded.formSymmetricDifference([group.id])
                }
            }
        }
        .warmCard()
        .opacity(groups.isEmpty ? 0 : 1)
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "folder").foregroundStyle(SillitaTheme.accent)
                Text(state.text("Destination", "Destino")).font(SillitaTheme.bodyMedium)
                Text(state.settings.organizationDestinationPath)
                    .font(SillitaTheme.body)
                    .foregroundStyle(SillitaTheme.secondaryInk)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 4)
                Button(state.text("Change...", "Cambiar...")) {
                    guard let path = FolderPicker.pick(
                        startingAt: state.settings.organizationDestinationURL, language: state.language)
                    else { return }
                    state.settings.organizationDestinationPath = path
                    plan?.destinationRoot = state.settings.organizationDestinationURL
                }
                .buttonStyle(.sillitaLink)
            }
            HStack(spacing: 12) {
                Button { state.activeTab = .overview } label: {
                    Text(state.text("Cancel", "Cancelar")).frame(maxWidth: .infinity)
                }
                .buttonStyle(.sillitaSecondary)
                .keyboardShortcut(.cancelAction)
                Button {
                    if let plan, state.organize(plan) { state.activeTab = .overview }
                } label: {
                    Text(state.text("Organize", "Organizar")).frame(maxWidth: .infinity)
                }
                .buttonStyle(.sillitaPrimary)
                .keyboardShortcut(.defaultAction)
                .disabled(!canOrganize)
            }
        }
        .padding(.horizontal, SillitaTheme.gutter)
        .padding(.vertical, 14)
        .overlay(alignment: .top) { SillitaTheme.hairline.frame(height: 1) }
    }

    private var canOrganize: Bool {
        plan?.groups.contains { $0.isEnabled && !$0.items.isEmpty } ?? false
    }
}

private struct GroupRow: View {
    @Binding var group: OrganizationGroup
    let isExpanded: Bool
    let toggleExpanded: () -> Void
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Toggle(state.text(
                    "Include \(group.folderName)", "Incluir \(group.folderName)"), isOn: $group.isEnabled)
                    .toggleStyle(.sillitaCheckbox)
                Image(systemName: "folder.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(SillitaTheme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    TextField(state.text("Folder name", "Nombre de la carpeta"), text: $group.folderName)
                        .textFieldStyle(.plain)
                        .font(SillitaTheme.bodyMedium)
                        .help(state.text("Click to change the name", "Haz clic para cambiar el nombre"))
                    if let reason = group.reason, !reason.isEmpty {
                        Text(reason)
                            .font(SillitaTheme.caption)
                            .foregroundStyle(SillitaTheme.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Button(action: toggleExpanded) {
                    HStack(spacing: 6) {
                        Text(fileCount(group.items.count, state.language))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(SillitaTheme.secondaryInk)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint(isExpanded
                    ? state.text("Hides the files", "Oculta los archivos")
                    : state.text("Shows the files", "Muestra los archivos"))
            }
            if isExpanded {
                LazyVStack(alignment: .leading, spacing: 5) {
                    ForEach(group.items) { item in
                        HStack(spacing: 7) {
                            FileIcon(item: item, size: 18)
                            Text(item.name).lineLimit(1).truncationMode(.middle)
                            Spacer(minLength: 4)
                            Text(item.formattedSize(for: state.language)).foregroundStyle(SillitaTheme.secondaryInk)
                        }
                        .font(SillitaTheme.caption)
                    }
                }
                .padding(.leading, 28)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .opacity(group.isEnabled ? 1 : 0.55)
        .animation(.easeOut(duration: 0.15), value: isExpanded)
    }
}

extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
