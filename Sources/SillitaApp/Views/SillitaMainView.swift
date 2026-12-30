import SwiftUI

/// Root of the main window: header, current screen and toast.
struct SillitaMainView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch state.activeTab {
                case .overview: OverviewView()
                case .files: FileListView()
                case .organize: OrganizeView()
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(SillitaTheme.background)
        .overlay(alignment: .bottom) { toast }
        .animation(.easeOut(duration: 0.2), value: state.toastMessage)
        .foregroundStyle(SillitaTheme.ink)
        .tint(SillitaTheme.accent)
        .ignoresSafeArea()
    }

    private var header: some View {
        ZStack {
            Text(title)
                .font(SillitaTheme.title)
            HStack {
                if state.activeTab != .overview {
                    Button { state.activeTab = .overview } label: { Image(systemName: "chevron.left") }
                        .help(state.text("Back", "Volver"))
                        .accessibilityLabel(state.text("Back", "Volver"))
                }
                Spacer()
                if state.activeTab != .settings {
                    Button { state.activeTab = .settings } label: { Image(systemName: "gearshape") }
                        .help(state.text("Settings", "Configuración"))
                        .accessibilityLabel(state.text("Settings", "Configuración"))
                }
            }
            .buttonStyle(.sillitaIcon)
            // Leaves room for the window's traffic lights.
            .padding(.leading, 76)
            .padding(.trailing, 10)
        }
        // Same height as the title bar, so everything lines up with the traffic lights.
        .frame(height: 28)
        .padding(.bottom, 8)
    }

    private var title: String {
        switch state.activeTab {
        case .settings: state.text("Settings", "Configuración")
        case .files where !state.storage.items.isEmpty: state.text(
            "The Chair (\(state.storage.items.count))", "La Silla (\(state.storage.items.count))")
        default: state.text("The Chair", "La Silla")
        }
    }

    /// Keeps the toast clear of the buttons at the bottom of each screen.
    private var toastInset: CGFloat {
        switch state.activeTab {
        case .files where !state.selectedFiles.isEmpty: 88
        case .organize: 112
        default: 16
        }
    }

    @ViewBuilder private var toast: some View {
        if let message = state.toastMessage {
            HStack(spacing: 12) {
                Text(message)
                    .font(SillitaTheme.body)
                    .lineLimit(3)
                if state.toastUndo != nil {
                    Button(state.text("Undo", "Deshacer")) { state.performToastUndo() }
                        .buttonStyle(.plain)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(SillitaTheme.bubbleAccent)
                }
            }
            .foregroundStyle(SillitaTheme.bubbleInk)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(SillitaTheme.bubbleFill, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(SillitaTheme.bubbleBorder) }
            .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
            .padding(.horizontal, SillitaTheme.gutter)
            .padding(.bottom, toastInset)
            .onTapGesture { state.dismissToast() }
            .transition(.opacity.combined(with: .offset(y: 12)))
        }
    }
}
