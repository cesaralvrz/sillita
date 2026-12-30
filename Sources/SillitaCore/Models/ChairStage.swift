/// How full the chair looks, derived from the number of items on it.
public enum ChairStage: String, CaseIterable, Sendable {
    /// No items.
    case empty
    /// 1–5 items.
    case light
    /// 6–19 items.
    case medium
    /// 20 or more items.
    case overflow

    /// The stage that corresponds to `count` items.
    public static func stage(for count: Int) -> ChairStage {
        switch count {
        case ..<1: .empty
        case 1...5: .light
        case 6...19: .medium
        default: .overflow
        }
    }

    /// Name of the ``ChairSkin/classic`` illustration for this stage.
    public var assetName: String { assetName(for: .classic) }

    /// Name of the illustration for this stage in `skin`.
    public func assetName(for skin: ChairSkin) -> String {
        switch skin {
        case .classic: "chair_\(rawValue)"
        case .pixel: "chair_pixel_\(rawValue)"
        case .clay: "chair_clay_\(rawValue)"
        }
    }

    /// Status line in ``ResolvedLanguage/current``.
    public var statusSubtitle: String { statusSubtitle(for: .current) }

    /// Short status line shown next to the chair.
    public func statusSubtitle(for language: ResolvedLanguage) -> String {
        switch self {
        case .empty: language.text("Your desktop is clean", "Tu escritorio está limpio")
        case .light: language.text("Just a couple of things here", "Un par de cosas por aquí")
        case .medium: language.text("Keep piling it on?", "¿Seguimos acumulando?")
        case .overflow: language.text("This chair can't take any more!", "¡Esta silla ya no puede más!")
        }
    }
}
