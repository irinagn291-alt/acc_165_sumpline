import Foundation

/// A rooted tree over the station graph: who leads to whom, how far along and how deep.
public struct TraverseTree: Equatable, Sendable {
    public var root: String
    public var parents: [String: String]
    public var alongMetres: [String: Double]
    public var depthMetres: [String: Double]

    public init(
        root: String,
        parents: [String: String],
        alongMetres: [String: Double],
        depthMetres: [String: Double]
    ) {
        self.root = root
        self.parents = parents
        self.alongMetres = alongMetres
        self.depthMetres = depthMetres
    }

    public func node(_ station: String) -> SectionNode? {
        guard let along = alongMetres[station], let depth = depthMetres[station] else { return nil }
        return SectionNode(station: station, alongMetres: along, depthMetres: depth)
    }

    public func children(of station: String) -> [String] {
        parents.filter { $0.value == station }.keys.sorted()
    }
}

/// Turns reduced legs into the main descending line plus the passages that branch off it.
public enum SectionTraverse {
    /// The shallowest station, which is where the survey starts from.
    public static func entrance(coordinates: [String: CartesianPoint]) -> String? {
        coordinates
            .sorted { lhs, rhs in
                lhs.value.z == rhs.value.z ? lhs.key < rhs.key : lhs.value.z > rhs.value.z
            }
            .first?.key
    }

    /// Breadth-first spanning tree, so `alongMetres` is the horizontal run from the entrance.
    public static func tree(
        legs: [ReducedLeg],
        coordinates: [String: CartesianPoint],
        entrance: String
    ) -> TraverseTree {
        var neighbours: [String: [(station: String, horizontal: Double)]] = [:]
        for leg in legs {
            let horizontal = hypot(leg.dx, leg.dy)
            neighbours[leg.fromStation, default: []].append((leg.toStation, horizontal))
            neighbours[leg.toStation, default: []].append((leg.fromStation, horizontal))
        }
        for key in neighbours.keys {
            neighbours[key]?.sort { $0.station < $1.station }
        }

        let entranceZ = coordinates[entrance]?.z ?? 0
        var parents: [String: String] = [:]
        var along: [String: Double] = [entrance: 0]
        var depth: [String: Double] = [entrance: 0]
        var queue = [entrance]
        var index = 0

        while index < queue.count {
            let current = queue[index]
            index += 1
            let currentAlong = along[current] ?? 0
            for edge in neighbours[current] ?? [] where along[edge.station] == nil {
                parents[edge.station] = current
                along[edge.station] = currentAlong + edge.horizontal
                let z = coordinates[edge.station]?.z ?? entranceZ
                depth[edge.station] = entranceZ - z
                queue.append(edge.station)
            }
        }

        return TraverseTree(root: entrance, parents: parents, alongMetres: along, depthMetres: depth)
    }

    /// Walks the parent links back to the root and returns the chain root-first.
    public static func chain(to station: String, tree: TraverseTree) -> [SectionNode] {
        var names: [String] = []
        var cursor: String? = station
        var guardCount = 0
        while let current = cursor, guardCount <= tree.alongMetres.count {
            names.append(current)
            cursor = tree.parents[current]
            guardCount += 1
        }
        return names.reversed().compactMap { tree.node($0) }
    }

    /// The station the survey currently bottoms out at.
    public static func deepest(in tree: TraverseTree) -> String? {
        tree.depthMetres
            .sorted { lhs, rhs in
                lhs.value == rhs.value ? lhs.key < rhs.key : lhs.value > rhs.value
            }
            .first?.key
    }

    public static func mainLine(legs: [ReducedLeg], coordinates: [String: CartesianPoint]) -> [SectionNode] {
        guard let entrance = entrance(coordinates: coordinates) else { return [] }
        let tree = tree(legs: legs, coordinates: coordinates, entrance: entrance)
        guard let bottom = deepest(in: tree) else { return [] }
        return chain(to: bottom, tree: tree)
    }

    /// Every subtree hanging off the main line, flattened into one dashed chain each.
    public static func branches(
        legs: [ReducedLeg],
        coordinates: [String: CartesianPoint],
        mainLine: [SectionNode]
    ) -> [SectionBranch] {
        guard let entrance = entrance(coordinates: coordinates) else { return [] }
        let tree = tree(legs: legs, coordinates: coordinates, entrance: entrance)
        let trunk = Set(mainLine.map(\.station))
        var found: [SectionBranch] = []

        for node in mainLine {
            for child in tree.children(of: node.station) where !trunk.contains(child) {
                let chain = descend(from: child, tree: tree, avoiding: trunk)
                if !chain.isEmpty {
                    found.append(SectionBranch(parent: node.station, nodes: chain))
                }
            }
        }
        return found
    }

    /// Order-independent key for a leg, so plan views can tell trunk from branch.
    public static func edgeKey(_ first: String, _ second: String) -> String {
        first <= second ? first + "\u{2194}" + second : second + "\u{2194}" + first
    }

    public static func trunkEdges(mainLine: [SectionNode]) -> Set<String> {
        guard mainLine.count > 1 else { return [] }
        var keys: Set<String> = []
        for index in 0..<(mainLine.count - 1) {
            keys.insert(edgeKey(mainLine[index].station, mainLine[index + 1].station))
        }
        return keys
    }

    private static func descend(
        from station: String,
        tree: TraverseTree,
        avoiding trunk: Set<String>
    ) -> [SectionNode] {
        var chain: [SectionNode] = []
        var cursor: String? = station
        var visited: Set<String> = []
        while let current = cursor, !visited.contains(current) {
            visited.insert(current)
            guard let node = tree.node(current) else { break }
            chain.append(node)
            let next = tree.children(of: current)
                .filter { !trunk.contains($0) && !visited.contains($0) }
                .max { lhs, rhs in (tree.depthMetres[lhs] ?? 0) < (tree.depthMetres[rhs] ?? 0) }
            cursor = next
        }
        return chain
    }
}
