import SillitaCore
import SwiftUI

struct OverviewView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        let count = state.storage.items.count
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ChairIllustration(
                stage: state.storage.chairStage, skin: state.settings.chairSkin,
                count: count, dimension: 230,
                isTargeted: state.isWindowDropTargeted, pulse: state.dropPulse)
            Spacer(minLength: 12).frame(maxHeight: 24)

            Text(headline(count: count))
                .font(SillitaTheme.headline)
            Text(state.storage.chairStage.statusSubtitle(for: state.language))
                .font(.system(size: 14))
                .foregroundStyle(SillitaTheme.secondaryInk)
                .padding(.top, 5)

            HStack(spacing: 12) {
                Button { state.activeTab = .files } label: {
                    Text(state.text("View files", "Ver archivos")).frame(maxWidth: .infinity)
                }
                .buttonStyle(.sillitaSecondary)
                Button { state.activeTab = .organize } label: {
                    Text(state.text("Tidy up ✨", "Recoger ✨")).frame(maxWidth: .infinity)
                }
                .buttonStyle(.sillitaPrimary)
            }
            .frame(maxWidth: 320)
            .padding(.top, 22)

            Spacer(minLength: 16)
            // The toast appears in the same place.
            hint.opacity(state.toastMessage == nil ? 1 : 0)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, SillitaTheme.gutter)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(SillitaTheme.accent, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                .padding(10)
                .opacity(state.isWindowDropTargeted ? 1 : 0)
        }
        .animation(.easeOut(duration: 0.15), value: state.isWindowDropTargeted)
    }

    private func headline(count: Int) -> String {
        guard count > 0 else { return state.text("Your chair is empty", "Tu silla está vacía") }
        let files = fileCount(count, state.language)
        return state.text("You have \(files) on the chair", "Tienes \(files) en la silla")
    }

    private var hint: some View {
        VStack(spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: hintSymbol)
                Text(hintText)
            }
            .font(.system(size: 12))
            .foregroundStyle(SillitaTheme.secondaryInk)
            HStack(spacing: 14) {
                Button(state.text("Collect Desktop now", "Recoger escritorio ahora")) { state.sweepDesktop() }
                if state.lastOrganizationResult != nil {
                    Button(state.text(
                        "Undo last tidy-up", "Deshacer última organización")) { state.undoLastOrganization() }
                }
            }
            .buttonStyle(.sillitaLink)
        }
    }

    private var hintSymbol: String {
        if state.isCaptureBlocked { return "exclamationmark.triangle" }
        return state.settings.captureMode == .manual ? "hand.draw" : "dot.radiowaves.left.and.right"
    }

    private var hintText: String {
        if state.isCaptureBlocked {
            return state.text(
                "Sillita isn't allowed to read the Desktop", "Sillita no tiene permiso para leer el Escritorio")
        }
        return state.settings.captureMode == .manual
            ? state.text("Drag files to the chair", "Arrastra archivos a la silla")
            : state.text("Automatically capturing the Desktop", "Capturando automáticamente el Escritorio")
    }
}
