import SillitaCore
import SwiftUI

/// Chair image that fills the space it is given. Pixel art keeps its hard edges.
struct ChairImage: View {
    let stage: ChairStage
    let skin: ChairSkin

    var body: some View {
        Image(nsImage: AssetLoader.chair(stage, skin: skin))
            .resizable()
            .interpolation(skin == .pixel ? .none : .high)
            .scaledToFit()
    }
}

/// Chair illustration that cross-fades between stages, bounces when something lands on it
/// and glows while files hover over it. Shared by the desktop widget and the main window.
struct ChairIllustration: View {
    let stage: ChairStage
    let skin: ChairSkin
    let count: Int
    let dimension: CGFloat
    let isTargeted: Bool
    let pulse: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(
                    colors: [SillitaTheme.accent.opacity(0.75), SillitaTheme.accent.opacity(0)],
                    center: .center, startRadius: dimension * 0.1, endRadius: dimension * 0.5))
                .scaleEffect(1.2)
                .opacity(isTargeted ? 1 : 0)

            ChairImage(stage: stage, skin: skin)
                .id(stage.assetName(for: skin))
                .transition(.opacity)
                .shadow(color: .black.opacity(0.24), radius: dimension * 0.045, y: dimension * 0.035)
                .keyframeAnimator(initialValue: Bounce(), trigger: pulse) { view, bounce in
                    view
                        .scaleEffect(x: bounce.x, y: bounce.y, anchor: .bottom)
                } keyframes: { _ in
                    let strength = reduceMotion ? 0.0 : 1.0
                    KeyframeTrack(\.x) {
                        CubicKeyframe(1 + 0.07 * strength, duration: 0.11)
                        CubicKeyframe(1 - 0.03 * strength, duration: 0.14)
                        SpringKeyframe(1, duration: 0.45, spring: .bouncy)
                    }
                    KeyframeTrack(\.y) {
                        CubicKeyframe(1 - 0.10 * strength, duration: 0.11)
                        CubicKeyframe(1 + 0.05 * strength, duration: 0.14)
                        SpringKeyframe(1, duration: 0.45, spring: .bouncy)
                    }
                }
        }
        .frame(width: dimension, height: dimension)
        .overlay(alignment: .topTrailing) {
            if count > 0 {
                CountBadge(count: count, fontSize: max(11, dimension * 0.085))
                    .padding(.top, dimension * 0.02)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .scaleEffect(isTargeted ? 1.07 : 1)
        .animation(.spring(duration: 0.3, bounce: 0.35), value: isTargeted)
        .animation(.easeInOut(duration: 0.35), value: stage)
        .animation(.easeInOut(duration: 0.35), value: skin)
        .animation(.spring(duration: 0.3), value: count)
    }

    private struct Bounce {
        var x = 1.0
        var y = 1.0
    }
}

struct CountBadge: View {
    let count: Int
    let fontSize: CGFloat

    var body: some View {
        Text(count, format: .number)
            .font(.system(size: fontSize, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .contentTransition(.numericText())
            .foregroundStyle(SillitaTheme.onPrimary)
            .padding(.horizontal, fontSize * 0.6)
            .padding(.vertical, fontSize * 0.25)
            .background(SillitaTheme.primaryFill, in: .capsule)
            // Ring in the opposite tone, so the badge stands out on any wallpaper.
            .overlay { Capsule().strokeBorder(SillitaTheme.onPrimary.opacity(0.35)) }
            .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
    }
}

/// Room around the chair inside its panel, for the glow and the message pill.
enum ChairMetrics {
    static let side: CGFloat = 32
    static let top: CGFloat = 44
    static let bottom: CGFloat = 18

    static func panelSize(for dimension: CGFloat) -> CGSize {
        CGSize(width: dimension + side * 2, height: dimension + top + bottom)
    }
}

/// Contents of the desktop widget. Purely visual: the panel's view handles the mouse.
struct ChairWidgetView: View {
    @Environment(AppState.self) private var state
    let interaction: ChairInteraction

    var body: some View {
        ChairIllustration(
            stage: state.storage.chairStage,
            skin: state.settings.chairSkin,
            count: state.storage.items.count,
            dimension: state.settings.chairSize.dimension,
            isTargeted: interaction.isDropTargeted,
            pulse: state.dropPulse
        )
        .padding(.bottom, ChairMetrics.bottom)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .overlay(alignment: .top) {
            if let message {
                Text(message)
                    .font(.system(size: 11.5, weight: .medium))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .foregroundStyle(SillitaTheme.bubbleInk)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(SillitaTheme.bubbleFill, in: .rect(cornerRadius: 12))
                    .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(SillitaTheme.bubbleBorder) }
                    .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                    .transition(.opacity.combined(with: .offset(y: 6)))
            }
        }
        .animation(.easeOut(duration: 0.18), value: message)
    }

    private var message: String? {
        if interaction.isDropTargeted { return state.text("Drop on chair", "Soltar en la silla") }
        // The main window shows its own toast.
        return state.isWindowVisible ? nil : state.toastMessage
    }
}

@MainActor
@Observable
final class ChairInteraction {
    var isDropTargeted = false
}
