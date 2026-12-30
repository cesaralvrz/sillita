import SillitaCore
import SwiftUI

struct OverviewView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        let count = state.storage.items.count
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ChairIllustration(
                stage: state.storage.chairStage, count: count, dimension: 230,
                isTargeted: state.isWindowDropTargeted, pulse: state.dropPulse)
            Spacer(minLength: 12).frame(maxHeight: 24)

            Text(count == 0 ? "Tu silla está vacía" : "Tienes \(fileCount(count)) en la silla")
                .font(SillitaTheme.headline)
            Text(state.storage.chairStage.statusSubtitle)
                .font(.system(size: 14))
                .foregroundStyle(SillitaTheme.secondaryInk)
                .padding(.top, 5)

            HStack(spacing: 12) {
                Button { state.activeTab = .files } label: {
                    Text("Ver archivos").frame(maxWidth: .infinity)
                }
                .buttonStyle(.sillitaSecondary)
                Button { state.activeTab = .organize } label: {
                    Text("Recoger ✨").frame(maxWidth: .infinity)
                }
                .buttonStyle(.sillitaPrimary)
                .disabled(count == 0)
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

    private var hint: some View {
        VStack(spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: hintSymbol)
                Text(hintText)
            }
            .font(.system(size: 12))
            .foregroundStyle(SillitaTheme.secondaryInk)
            HStack(spacing: 14) {
                Button("Recoger escritorio ahora") { state.sweepDesktop() }
                if state.lastOrganizationResult != nil {
                    Button("Deshacer última organización") { state.undoLastOrganization() }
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
        if state.isCaptureBlocked { return "Sillita no tiene permiso para leer el Escritorio" }
        return state.settings.captureMode == .manual
            ? "Arrastra archivos a la silla" : "Capturando automáticamente el Escritorio"
    }
}
