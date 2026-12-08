/// Strength of the tint applied to the whole Liquid Glass bar, chosen with
/// the Settings slider. The focused tab's frosted chip derives from the
/// same value so it always reads one step above the bar around it.
enum BarTint {
    /// UserDefaults key; the stored value is the bar tint opacity itself.
    static let storageKey = "barTint"

    /// 0 is pure clear glass, almost transparent.
    static let `default`: Double = 0.0

    /// The bar rides on the `.clear` glass variant, so the slider spans
    /// nearly the full range: 0 is almost see-through, 0.95 is almost solid.
    static let range: ClosedRange<Double> = 0.0...0.95

    /// The tint fill is primary-colored, the same color as the bar's text —
    /// past this point the bar reads as primary-colored and the foreground
    /// must flip to the theme's opposite color to stay legible.
    static func flipsForeground(for tint: Double) -> Bool {
        tint >= 0.5
    }

    /// The active chip sits a fixed frost step above the bar tint, capped
    /// just under fully opaque so a maxed slider never produces a solid slab.
    static func activeFillOpacity(for tint: Double) -> Double {
        min(tint + 0.26, 0.98)
    }

    /// The chip's rim is a step brighter than its fill, so the focused tab
    /// keeps a crisp edge on the frosted island.
    static func activeStrokeOpacity(for tint: Double) -> Double {
        min(activeFillOpacity(for: tint) + 0.14, 1)
    }
}
