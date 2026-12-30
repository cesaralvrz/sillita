/// Visual style of the chair illustrations.
public enum ChairSkin: String, CaseIterable, Codable, Identifiable, Sendable, LocalizedNaming {
    case classic, pixel, clay

    public var id: String { rawValue }

    public func displayName(for language: ResolvedLanguage) -> String {
        switch self {
        case .classic: language.text("Wood", "Madera")
        case .pixel: language.text("Pixel", "Pixel")
        case .clay: language.text("Clay", "Arcilla")
        }
    }
}
