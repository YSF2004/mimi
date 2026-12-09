import CoreGraphics

/// How far something follows a pull past its edge: one-to-one at first, then harder and harder,
/// never past `limit`. The curve iOS uses when a scroll view is pulled beyond its end.
/// After Nathan Gitter's fluid-interfaces (Apache-2.0), rewritten.
enum Stretch {
    static func rubberBand(_ offset: CGFloat, limit: CGFloat, coefficient: CGFloat = 0.55) -> CGFloat {
        guard offset > 0, limit > 0 else { return 0 }
        return (1 - 1 / (offset * coefficient / limit + 1)) * limit
    }
}
