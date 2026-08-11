import CoreGraphics
import Foundation

/// One vertex of the cross-section: how far along the traverse it sits and how deep it is.
/// `depthMetres` is positive downwards, measured from the entrance.
public struct SectionNode: Identifiable, Equatable, Sendable {
    public var station: String
    public var alongMetres: Double
    public var depthMetres: Double

    public var id: String { station }

    public init(station: String, alongMetres: Double, depthMetres: Double) {
        self.station = station
        self.alongMetres = alongMetres
        self.depthMetres = depthMetres
    }
}

/// A passage that leaves the main line at `parent` and is drawn dashed.
public struct SectionBranch: Identifiable, Equatable, Sendable {
    public var parent: String
    public var nodes: [SectionNode]

    public var id: String { parent + ">" + (nodes.first?.station ?? "") }

    public init(parent: String, nodes: [SectionNode]) {
        self.parent = parent
        self.nodes = nodes
    }
}

/// The mapping window between survey metres and canvas points.
public struct SectionFrame: Equatable, Sendable {
    public var alongSpan: Double
    public var depthTicks: [Double]

    public var depthSpan: Double { depthTicks.last ?? 0 }

    public init(alongSpan: Double, depthTicks: [Double]) {
        self.alongSpan = alongSpan
        self.depthTicks = depthTicks
    }
}

public enum DepthSectionGeometry {
    /// Rounds a raw interval up to the nearest 1, 2, 2.5, 5 or 10 times a power of ten.
    public static func niceStep(_ raw: Double) -> Double {
        guard raw.isFinite, raw > 0 else { return 1 }
        let exponent = floor(log10(raw))
        let magnitude = pow(10, exponent)
        let normalized = raw / magnitude
        let ladder: [Double] = [1, 2, 2.5, 5, 10]
        let stepped = ladder.first { normalized <= $0 + 1e-9 } ?? 10
        return stepped * magnitude
    }

    /// Depth-scale ticks derived from the survey itself. The top tick sits at or just past
    /// the deepest station — never a half-empty board from an overshot nice number.
    public static func depthTicks(deepestMetres: Double, divisions: Int = 4) -> [Double] {
        guard divisions > 0 else { return [0] }
        guard deepestMetres.isFinite, deepestMetres > 0 else { return [0] }
        var step = niceStep(deepestMetres / Double(divisions))
        var last = (deepestMetres / step).rounded(.up) * step
        if last > deepestMetres * 1.25 {
            let finer = niceStep(deepestMetres / Double(divisions + 1))
            let finerLast = (deepestMetres / finer).rounded(.up) * finer
            if finerLast <= last {
                step = finer
                last = finerLast
            }
        }
        var ticks: [Double] = []
        var value = 0.0
        while value <= last + 1e-9 {
            ticks.append((value * 1_000).rounded() / 1_000)
            value += step
        }
        return ticks
    }

    public static func frame(
        mainLine: [SectionNode],
        branches: [SectionBranch] = [],
        divisions: Int = 4
    ) -> SectionFrame {
        let all = mainLine + branches.flatMap(\.nodes)
        let along = all.map(\.alongMetres).max() ?? 0
        let depth = all.map(\.depthMetres).max() ?? 0
        return SectionFrame(alongSpan: along, depthTicks: depthTicks(deepestMetres: depth, divisions: divisions))
    }

    /// Places a node in canvas space; `rect` is the plot area, excluding the depth-scale column.
    public static func plot(_ node: SectionNode, frame: SectionFrame, in rect: CGRect) -> CGPoint {
        let alongSpan = max(frame.alongSpan, 0.001)
        let depthSpan = max(frame.depthSpan, 0.001)
        return CGPoint(
            x: rect.minX + CGFloat(min(max(node.alongMetres / alongSpan, 0), 1)) * rect.width,
            y: rect.minY + CGFloat(min(max(node.depthMetres / depthSpan, 0), 1)) * rect.height
        )
    }

    /// The y position of a depth-scale tick in canvas space.
    public static func tickOffset(_ depthMetres: Double, frame: SectionFrame, in rect: CGRect) -> CGFloat {
        let depthSpan = max(frame.depthSpan, 0.001)
        return rect.minY + CGFloat(min(max(depthMetres / depthSpan, 0), 1)) * rect.height
    }

    /// Formats a tick the way the prototype scale reads it, with a true minus sign.
    public static func tickLabel(_ depthMetres: Double) -> String {
        guard depthMetres > 0 else { return "0" }
        let rounded = (depthMetres * 10).rounded() / 10
        let text = rounded == rounded.rounded() ? String(Int(rounded)) : String(format: "%.1f", rounded)
        return "\u{2212}" + text
    }

    /// The node whose plotted position is closest to `point`, within `limit` points.
    public static func nearestNode(
        to point: CGPoint,
        among nodes: [SectionNode],
        frame: SectionFrame,
        in rect: CGRect,
        limit: CGFloat = 30
    ) -> SectionNode? {
        var best: SectionNode?
        var bestDistance = limit
        for node in nodes {
            let placed = plot(node, frame: frame, in: rect)
            let distance = hypot(placed.x - point.x, placed.y - point.y)
            if distance <= bestDistance {
                bestDistance = distance
                best = node
            }
        }
        return best
    }
}
