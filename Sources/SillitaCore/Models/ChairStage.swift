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

    /// Name of the illustration for this stage.
    public var assetName: String { "chair_\(rawValue)" }

    /// Short Spanish status line shown next to the chair.
    public var statusSubtitle: String {
        switch self {
        case .empty: "Tu escritorio está limpio"
        case .light: "Un par de cosas por aquí"
        case .medium: "¿Seguimos acumulando?"
        case .overflow: "¡Esta silla ya no puede más!"
        }
    }
}
