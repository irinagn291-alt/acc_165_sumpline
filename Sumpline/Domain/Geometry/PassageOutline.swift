import CoreGraphics
import Foundation

/// Draws the passage the way an LRUD reading describes it: a box around the station.
public enum PassageOutline {
    /// Outline in metres relative to the station, x to the right, y upwards.
    public static func corners(left: Double, right: Double, up: Double, down: Double) -> [CGPoint] {
        let l = max(left, 0)
        let r = max(right, 0)
        let u = max(up, 0)
        let d = max(down, 0)
        return [
            CGPoint(x: -l, y: u),
            CGPoint(x: r, y: u),
            CGPoint(x: r, y: -d),
            CGPoint(x: -l, y: -d)
        ]
    }

    public static func areaSquareMetres(left: Double, right: Double, up: Double, down: Double) -> Double {
        (max(left, 0) + max(right, 0)) * (max(up, 0) + max(down, 0))
    }

    /// Scale that fits the widest passage in a set into the given drawing side.
    public static func fitScale(
        legs: [(left: Double, right: Double, up: Double, down: Double)],
        side: CGFloat
    ) -> CGFloat {
        let widest = legs.map { max($0.left + $0.right, $0.up + $0.down) }.max() ?? 1
        guard widest > 0 else { return 1 }
        return side / CGFloat(widest)
    }
}
