import CoreGraphics
import Foundation

/// A square window over the surveyed area, so plan and network views keep true proportions.
public struct PlanWindow: Equatable, Sendable {
    public var minEast: Double
    public var minNorth: Double
    public var span: Double

    public init(minEast: Double, minNorth: Double, span: Double) {
        self.minEast = minEast
        self.minNorth = minNorth
        self.span = span
    }
}

public enum PlanProjection {
    public static func window(coordinates: [String: CartesianPoint]) -> PlanWindow {
        let easts = coordinates.values.map(\.x)
        let norths = coordinates.values.map(\.y)
        let minEast = easts.min() ?? 0
        let maxEast = easts.max() ?? 0
        let minNorth = norths.min() ?? 0
        let maxNorth = norths.max() ?? 0
        let span = max(maxEast - minEast, maxNorth - minNorth)
        return PlanWindow(minEast: minEast, minNorth: minNorth, span: max(span, 1))
    }

    /// Places a coordinate with north up and east right, centred inside `rect`.
    public static func place(_ point: CartesianPoint, window: PlanWindow, in rect: CGRect) -> CGPoint {
        let side = min(rect.width, rect.height)
        let originX = rect.midX - side / 2
        let originY = rect.midY - side / 2
        let unitEast = (point.x - window.minEast) / window.span
        let unitNorth = (point.y - window.minNorth) / window.span
        return CGPoint(
            x: originX + CGFloat(unitEast) * side,
            y: originY + side - CGFloat(unitNorth) * side
        )
    }

    /// Counts passage bearings into equal sectors starting due north.
    public static func bearingBins(_ bearings: [Double], sectors: Int = 12) -> [Int] {
        guard sectors > 0 else { return [] }
        var bins = Array(repeating: 0, count: sectors)
        let width = 360.0 / Double(sectors)
        for bearing in bearings {
            var normalized = bearing.truncatingRemainder(dividingBy: 360)
            if normalized < 0 { normalized += 360 }
            let index = min(Int(normalized / width), sectors - 1)
            bins[index] += 1
        }
        return bins
    }

    /// Station connection count, used to pick out junctions in the network view.
    public static func stationDegrees(legs: [ReducedLeg]) -> [String: Int] {
        var degrees: [String: Int] = [:]
        for leg in legs {
            degrees[leg.fromStation, default: 0] += 1
            degrees[leg.toStation, default: 0] += 1
        }
        return degrees
    }

    /// A round scale-bar length that covers between a fifth and a half of the drawn width.
    public static func scaleBarMetres(window: PlanWindow) -> Double {
        DepthSectionGeometry.niceStep(window.span / 4)
    }
}
