import CoreGraphics
import Foundation

/// The three semi-axes of a closure error ellipse, in metres and radians.
public struct ClosureEllipse: Equatable, Sendable {
    public var semiMajorMetres: Double
    public var semiMinorMetres: Double
    public var rotationRadians: Double

    public init(semiMajorMetres: Double, semiMinorMetres: Double, rotationRadians: Double) {
        self.semiMajorMetres = semiMajorMetres
        self.semiMinorMetres = semiMinorMetres
        self.rotationRadians = rotationRadians
    }
}

/// Plots a loop as a plan traverse plus the misclosure that fails to bring it home.
public enum ClosureFigure {
    /// Cumulative plan positions of the loop, starting at the origin. Metres east / north.
    public static func outline(result: LoopClosureResult) -> [CGPoint] {
        var points = [CGPoint.zero]
        var east = 0.0
        var north = 0.0
        for leg in loopLegs(result) {
            east += leg.dx
            north += leg.dy
            points.append(CGPoint(x: east, y: north))
        }
        return points
    }

    /// Same walk with the misclosure distributed, so the figure closes on itself.
    public static func correctedOutline(result: LoopClosureResult) -> [CGPoint] {
        var points = [CGPoint.zero]
        var east = 0.0
        var north = 0.0
        for leg in result.correctedLegs {
            east += leg.dx
            north += leg.dy
            points.append(CGPoint(x: east, y: north))
        }
        return points
    }

    /// Horizontal closure error sets the major axis, vertical error the minor.
    public static func ellipse(result: LoopClosureResult) -> ClosureEllipse {
        let horizontal = hypot(result.misclosureX, result.misclosureY)
        let vertical = abs(result.misclosureZ)
        let rotation = atan2(result.misclosureY, result.misclosureX)
        return ClosureEllipse(
            semiMajorMetres: max(horizontal, vertical),
            semiMinorMetres: min(horizontal, vertical),
            rotationRadians: horizontal >= vertical ? rotation : rotation + .pi / 2
        )
    }

    /// How many times the misclosure must be magnified to be legible beside the loop.
    public static func exaggeration(result: LoopClosureResult, target: Double = 0.22) -> Double {
        let extent = span(outline(result: result))
        let error = hypot(result.misclosureX, result.misclosureY)
        guard extent > 0, error > 0 else { return 1 }
        return max(1, (extent * target) / error)
    }

    public static func span(_ points: [CGPoint]) -> Double {
        guard !points.isEmpty else { return 0 }
        let xs = points.map { Double($0.x) }
        let ys = points.map { Double($0.y) }
        let width = (xs.max() ?? 0) - (xs.min() ?? 0)
        let height = (ys.max() ?? 0) - (ys.min() ?? 0)
        return max(width, height)
    }

    /// Grades the loop the way a surveyor reads a closure: tighter than 1 in 200 is good.
    public static func verdict(relativeError: Double) -> String {
        switch relativeError {
        case ..<0.005: return "Within grade 5"
        case ..<0.02: return "Acceptable"
        default: return "Resurvey advised"
        }
    }

    private static func loopLegs(_ result: LoopClosureResult) -> [ReducedLeg] {
        result.correctedLegs.isEmpty ? [] : uncorrected(result)
    }

    private static func uncorrected(_ result: LoopClosureResult) -> [ReducedLeg] {
        let total = result.totalLoopLength
        guard total > 0 else { return result.correctedLegs }
        return result.correctedLegs.map { leg in
            let share = leg.length / total
            return ReducedLeg(
                fromStation: leg.fromStation,
                toStation: leg.toStation,
                dx: leg.dx + result.misclosureX * share,
                dy: leg.dy + result.misclosureY * share,
                dz: leg.dz + result.misclosureZ * share,
                length: leg.length
            )
        }
    }
}
