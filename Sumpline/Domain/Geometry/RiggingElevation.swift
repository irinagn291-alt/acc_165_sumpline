import Foundation

/// One point where the rope is held or deflected on the way down a pitch.
public struct RopeHold: Equatable, Sendable {
    public enum Role: String, Sendable {
        case head
        case rebelay
        case deviation
        case landing
    }

    public var role: Role
    public var depthMetres: Double
    public var offsetMetres: Double

    public init(role: Role, depthMetres: Double, offsetMetres: Double) {
        self.role = role
        self.depthMetres = depthMetres
        self.offsetMetres = offsetMetres
    }
}

/// Turns a pitch record into the elevation the rigging screen draws.
public enum RiggingElevation {
    /// Rebelays split the pitch into equal drops.
    public static func rebelayDepths(depthMetres: Double, rebelays: Int) -> [Double] {
        guard depthMetres > 0, rebelays > 0 else { return [] }
        return (1...rebelays).map { depthMetres * Double($0) / Double(rebelays + 1) }
    }

    /// Deviations sit mid-drop, taking the longest free hangs first.
    public static func deviationDepths(depthMetres: Double, rebelays: Int, deviations: Int) -> [Double] {
        guard depthMetres > 0, deviations > 0 else { return [] }
        let anchors = [0] + rebelayDepths(depthMetres: depthMetres, rebelays: rebelays) + [depthMetres]
        var gaps: [(midpoint: Double, length: Double)] = []
        for index in 0..<(anchors.count - 1) {
            let top = anchors[index]
            let bottom = anchors[index + 1]
            gaps.append(((top + bottom) / 2, bottom - top))
        }
        let chosen = gaps
            .sorted { lhs, rhs in
                lhs.length == rhs.length ? lhs.midpoint < rhs.midpoint : lhs.length > rhs.length
            }
            .prefix(deviations)
            .map(\.midpoint)
        return chosen.sorted()
    }

    /// The rope line from pitch head to landing, zig-zagging through its holds.
    public static func ropeLine(depthMetres: Double, rebelays: Int, deviations: Int) -> [RopeHold] {
        guard depthMetres > 0 else { return [] }
        var holds: [RopeHold] = [RopeHold(role: .head, depthMetres: 0, offsetMetres: 0)]

        for (index, depth) in rebelayDepths(depthMetres: depthMetres, rebelays: rebelays).enumerated() {
            let offset = index.isMultiple(of: 2) ? 1.0 : -1.0
            holds.append(RopeHold(role: .rebelay, depthMetres: depth, offsetMetres: offset))
        }
        for (index, depth) in deviationDepths(depthMetres: depthMetres, rebelays: rebelays, deviations: deviations).enumerated() {
            let offset = index.isMultiple(of: 2) ? -1.8 : 1.8
            holds.append(RopeHold(role: .deviation, depthMetres: depth, offsetMetres: offset))
        }
        holds.append(RopeHold(role: .landing, depthMetres: depthMetres, offsetMetres: 0))
        return holds.sorted { lhs, rhs in
            lhs.depthMetres == rhs.depthMetres ? lhs.role.rawValue < rhs.role.rawValue : lhs.depthMetres < rhs.depthMetres
        }
    }

    /// Metres of rope still to pack; zero when the bag already holds enough.
    public static func shortfallMetres(packedMetres: Double, requiredMetres: Double) -> Double {
        max(0, requiredMetres - packedMetres)
    }

    /// Widest lateral excursion of the rope, used to size the drawing.
    public static func lateralSpanMetres(_ holds: [RopeHold]) -> Double {
        let offsets = holds.map(\.offsetMetres)
        guard let low = offsets.min(), let high = offsets.max() else { return 1 }
        return max(high - low, 1)
    }
}
