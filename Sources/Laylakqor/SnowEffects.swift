import simd

/// What the snowman and the snowplow do to the snow beyond the drift they stand in: the simulation carries it out, so
/// snow they throw lands somewhere instead of vanishing.
protocol SnowEffects: AnyObject {
    /// Loose snow of `area` square points flung from `position`; it lands on whatever drift it falls on.
    func fling(_ area: Float, at position: SIMD2<Float>, velocity: SIMD2<Float>)
    /// A puff of powder that fades; it carries no snow.
    func powder(at position: SIMD2<Float>, velocity: SIMD2<Float>)
    /// A snowball bursting against the glass: a big one comes at the viewer and jolts the screen.
    func splat(at point: SIMD2<Float>, big: Bool)
}

/// Where the Dock sits on the screen.
enum DockSide {
    case bottom, left, right
}
