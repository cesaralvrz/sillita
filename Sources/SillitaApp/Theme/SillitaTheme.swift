import AppKit
import SillitaCore
import SwiftUI

/// Warm palette of the app: parchment in light mode, espresso in dark mode.
/// Every color adapts by itself to the appearance of the view or window that draws it.
enum SillitaTheme {
    // MARK: Colors
    static let windowBackground = dynamic(light: 0xFAF3E8, dark: 0x1E1B18)
    static let background = Color(nsColor: windowBackground)
    static let surface = color(light: 0xF2E7D8, dark: 0x2A2521)
    static let hairline = color(light: 0xE3D5C3, dark: 0x3E3731)
    static let ink = color(light: 0x231F1D, dark: 0xF5ECE0)
    static let secondaryInk = color(light: 0x6F655E, dark: 0xADA296)
    /// For icons, fills and outlines. Use ``accentInk`` for text.
    static let accent = color(light: 0xC87D32, dark: 0xE09648)
    /// Deeper than ``accent`` in light mode, where honey amber is too pale for small text.
    static let accentInk = color(light: 0x8F5212, dark: 0xE09648)
    static let success = color(light: 0x3F7A3A, dark: 0x8CBF7A)
    static let failure = color(light: 0xB3392B, dark: 0xEB8E7A)

    // Controls
    /// Strongest contrast with the background: main buttons, active chips and the count badge.
    static let primaryFill = color(light: 0x231F1D, dark: 0xF2E7D8)
    static let primaryFillHover = color(light: 0x383431, dark: 0xFCF5EA)
    static let onPrimary = color(light: 0xFAF3E8, dark: 0x1E1B18)
    static let secondaryFill = color(light: 0xFAF3E8, dark: 0x2A2521)
    static let secondaryFillHover = color(light: 0xF4EDE2, dark: 0x352F2A)
    static let buttonBorder = color(light: 0xD8C9B6, dark: 0x4D443C)
    /// Outline of an empty selection circle.
    static let controlOutline = color(light: 0x968676, dark: 0x85796D)
    static let fieldFill = color(light: 0xFFFFFF, lightAlpha: 0.55, dark: 0x171412)
    static let rowHover = color(light: 0xF2E7D8, lightAlpha: 0.7, dark: 0x2A2521)
    static let rowSelection = color(light: 0xC87D32, lightAlpha: 0.13, dark: 0xE09648, darkAlpha: 0.16)

    // Messages that float over the window or the wallpaper; dark in both modes.
    static let bubbleFill = color(light: 0x231F1D, dark: 0x3A332D)
    static let bubbleBorder = color(light: 0xFAF3E8, lightAlpha: 0.2, dark: 0x5A5047)
    static let bubbleInk = color(light: 0xFAF3E8, dark: 0xF5ECE0)
    static let bubbleAccent = color(light: 0xF2B86B, dark: 0xF2B86B)

    private static func color(
        light: UInt32, lightAlpha: CGFloat = 1, dark: UInt32, darkAlpha: CGFloat = 1
    ) -> Color {
        Color(nsColor: dynamic(light: light, lightAlpha: lightAlpha, dark: dark, darkAlpha: darkAlpha))
    }

    private static func dynamic(
        light: UInt32, lightAlpha: CGFloat = 1, dark: UInt32, darkAlpha: CGFloat = 1
    ) -> NSColor {
        let lightColor = NSColor(hex: light, alpha: lightAlpha)
        let darkColor = NSColor(hex: dark, alpha: darkAlpha)
        return NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? darkColor : lightColor
        }
    }

    // MARK: Typography
    static let headline = Font.system(size: 21, weight: .semibold, design: .rounded)
    static let title = Font.system(size: 15, weight: .semibold, design: .rounded)
    static let body = Font.system(size: 13)
    static let bodyMedium = Font.system(size: 13, weight: .medium)
    static let caption = Font.system(size: 11.5)

    static let gutter: CGFloat = 20
}

private extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat) {
        self.init(
            srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

extension AppAppearancePreference {
    /// Value for `NSApplication.appearance`; `nil` follows macOS.
    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

/// High-contrast pill for the main action of a screen.
struct SillitaPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SillitaButtonBody(
            configuration: configuration, foreground: SillitaTheme.onPrimary,
            background: SillitaTheme.primaryFill, hoverBackground: SillitaTheme.primaryFillHover,
            border: .clear)
    }
}

/// Quiet pill with a border.
struct SillitaSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SillitaButtonBody(
            configuration: configuration, foreground: SillitaTheme.ink,
            background: SillitaTheme.secondaryFill, hoverBackground: SillitaTheme.secondaryFillHover,
            border: SillitaTheme.buttonBorder)
    }
}

private struct SillitaButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let foreground: Color
    let background: Color
    let hoverBackground: Color
    let border: Color
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlSize) private var controlSize
    @State private var isHovered = false

    var body: some View {
        let small = controlSize == .small || controlSize == .mini
        configuration.label
            .font(.system(size: small ? 12 : 13, weight: .medium))
            .lineLimit(1)
            .padding(.horizontal, small ? 11 : 18)
            .padding(.vertical, small ? 5 : 9)
            .foregroundStyle(foreground)
            .background(isHovered && isEnabled ? hoverBackground : background, in: .rect(cornerRadius: small ? 8 : 11))
            .overlay {
                RoundedRectangle(cornerRadius: small ? 8 : 11).strokeBorder(border)
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .contentShape(.rect)
            .onHover { isHovered = $0 }
    }
}

/// Small borderless icon with a warm hover background.
struct SillitaIconButtonStyle: ButtonStyle {
    var size: CGFloat = 28

    func makeBody(configuration: Configuration) -> some View {
        IconBody(configuration: configuration, size: size)
    }

    private struct IconBody: View {
        let configuration: ButtonStyleConfiguration
        let size: CGFloat
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(.system(size: size * 0.46, weight: .medium))
                .foregroundStyle(isHovered ? SillitaTheme.ink : SillitaTheme.secondaryInk)
                .frame(width: size, height: size)
                .background(isHovered ? SillitaTheme.hairline : .clear, in: .rect(cornerRadius: size * 0.28))
                .opacity(configuration.isPressed ? 0.6 : 1)
                .contentShape(.rect)
                .onHover { isHovered = $0 }
        }
    }
}

/// Text-only button in the accent color.
struct SillitaLinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(SillitaTheme.accentInk)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(.rect)
    }
}

extension ButtonStyle where Self == SillitaPrimaryButtonStyle {
    static var sillitaPrimary: Self { .init() }
}
extension ButtonStyle where Self == SillitaSecondaryButtonStyle {
    static var sillitaSecondary: Self { .init() }
}
extension ButtonStyle where Self == SillitaIconButtonStyle {
    static var sillitaIcon: Self { .init() }
    static func sillitaIcon(size: CGFloat) -> Self { .init(size: size) }
}
extension ButtonStyle where Self == SillitaLinkButtonStyle {
    static var sillitaLink: Self { .init() }
}

/// Checkbox in the app's accent color; the native one always uses the system accent.
struct SillitaCheckboxStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                .font(.system(size: 16))
                .foregroundStyle(configuration.isOn ? SillitaTheme.accent : SillitaTheme.secondaryInk)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}

extension ToggleStyle where Self == SillitaCheckboxStyle {
    static var sillitaCheckbox: Self { .init() }
}

extension View {
    /// Warm surface with a hairline border.
    func warmCard(cornerRadius: CGFloat = 12) -> some View {
        background(SillitaTheme.surface.opacity(0.55), in: .rect(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius).strokeBorder(SillitaTheme.hairline)
            }
    }

    /// Text field look that matches the cards.
    func warmField() -> some View {
        textFieldStyle(.plain)
            .font(SillitaTheme.body)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(SillitaTheme.fieldFill, in: .rect(cornerRadius: 9))
            .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(SillitaTheme.hairline) }
    }
}
