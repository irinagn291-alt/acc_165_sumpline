import CoreGraphics
import Foundation

/// The maths behind dragging a bearing on the rose and an inclination on the clino arc.
public enum CompassDial {
    /// Screen-space drag to a magnetic bearing: zero is up, values grow clockwise.
    public static func bearing(at point: CGPoint, centre: CGPoint) -> Double {
        let east = Double(point.x - centre.x)
        let north = Double(centre.y - point.y)
        guard east != 0 || north != 0 else { return 0 }
        var degrees = atan2(east, north) * 180 / .pi
        if degrees < 0 { degrees += 360 }
        return degrees
    }

    /// Screen-space drag to an inclination: up is positive, down negative, clamped to ±90°.
    public static func clino(at point: CGPoint, centre: CGPoint, limit: Double = 90) -> Double {
        let run = abs(Double(point.x - centre.x))
        let rise = Double(centre.y - point.y)
        guard run != 0 || rise != 0 else { return 0 }
        let degrees = atan2(rise, max(run, 0.0001)) * 180 / .pi
        return min(max(degrees, -limit), limit)
    }

    /// Rounds a reading to the precision the instrument can actually be read to.
    public static func snap(_ value: Double, to step: Double) -> Double {
        guard step > 0 else { return value }
        return (value / step).rounded() * step
    }

    public static func normalizedBearing(_ degrees: Double) -> Double {
        var value = degrees.truncatingRemainder(dividingBy: 360)
        if value < 0 { value += 360 }
        return value
    }

    /// Where a bearing lands on a rose of the given radius.
    public static func spokeEnd(bearingDegrees: Double, centre: CGPoint, radius: CGFloat) -> CGPoint {
        let radians = normalizedBearing(bearingDegrees) * .pi / 180
        return CGPoint(
            x: centre.x + radius * CGFloat(sin(radians)),
            y: centre.y - radius * CGFloat(cos(radians))
        )
    }

    /// Where an inclination lands on the clino arc, drawn to the right of the rose.
    public static func arcEnd(clinoDegrees: Double, centre: CGPoint, radius: CGFloat) -> CGPoint {
        let clamped = min(max(clinoDegrees, -90), 90)
        let radians = clamped * .pi / 180
        return CGPoint(
            x: centre.x + radius * CGFloat(cos(radians)),
            y: centre.y - radius * CGFloat(sin(radians))
        )
    }

    /// The backsight a surveyor should read after a given foresight.
    public static func expectedBacksight(compassDegrees: Double, clinoDegrees: Double) -> (compass: Double, clino: Double) {
        (normalizedBearing(compassDegrees + 180), -clinoDegrees)
    }
}
