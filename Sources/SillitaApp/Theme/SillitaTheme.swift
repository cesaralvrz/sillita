import SwiftUI

enum SillitaTheme {
    // MARK: Colors
    static let background = Color(red: 0.980, green: 0.953, blue: 0.910)  // #FAF3E8
    static let surface = Color(red: 0.949, green: 0.906, blue: 0.847)  // #F2E7D8
    static let hairline = Color(red: 0.890, green: 0.835, blue: 0.765)  // #E3D5C3
    static let buttonBorder = Color(red: 0.847, green: 0.788, blue: 0.714)  // #D8C9B6
    static let ink = Color(red: 0.137, green: 0.122, blue: 0.114)  // #231F1D
    static let secondaryInk = Color(red: 0.435, green: 0.396, blue: 0.369)  // #6F655E
    static let accent = Color(red: 0.784, green: 0.490, blue: 0.196)  // #C87D32

    // MARK: Typography
    static let headline = Font.system(size: 21, weight: .semibold, design: .rounded)
    static let title = Font.system(size: 15, weight: .semibold, design: .rounded)
    static let body = Font.system(size: 13)
    static let bodyMedium = Font.system(size: 13, weight: .medium)
    static let caption = Font.system(size: 11.5)

    static let gutter: CGFloat = 20
}

/// Dark pill for the main action of a screen.
struct SillitaPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SillitaButtonBody(
            configuration: configuration, foreground: SillitaTheme.background,
            background: SillitaTheme.ink, border: .clear)
    }
}

/// Cream pill with a border.
struct SillitaSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SillitaButtonBody(
            configuration: configuration, foreground: SillitaTheme.ink,
            background: SillitaTheme.background, border: SillitaTheme.buttonBorder)
    }
}

private struct SillitaButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let foreground: Color
    let background: Color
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
            .background(background, in: .rect(cornerRadius: small ? 8 : 11))
            .overlay {
                RoundedRectangle(cornerRadius: small ? 8 : 11).strokeBorder(border)
            }
            .brightness(isHovered && isEnabled ? (border == .clear ? 0.08 : -0.025) : 0)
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
            .foregroundStyle(SillitaTheme.accent)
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
            .background(.white.opacity(0.55), in: .rect(cornerRadius: 9))
            .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(SillitaTheme.hairline) }
    }
}
