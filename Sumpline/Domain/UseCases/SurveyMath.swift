import Foundation

/// Polar reduction, loop detection and proportional misclosure distribution.
public enum SurveyMath {
    public static func reduceLeg(
        tapeMetres: Double,
        compassDegrees: Double,
        clinoDegrees: Double,
        declinationDegrees: Double = 0,
        tapeCalibration: Double = 1
    ) -> (dx: Double, dy: Double, dz: Double, length: Double) {
        let length = max(0, tapeMetres) * tapeCalibration
        let bearing = (compassDegrees + declinationDegrees) * .pi / 180
        let clino = clinoDegrees * .pi / 180
        let horizontal = length * cos(clino)
        let dx = horizontal * sin(bearing)
        let dy = horizontal * cos(bearing)
        let dz = length * sin(clino)
        return (dx, dy, dz, length)
    }

    public static func reduceLegs(_ legs: [SurveyLeg], declinationDegrees: Double = 0) -> [ReducedLeg] {
        legs.map { leg in
            let r = reduceLeg(
                tapeMetres: leg.tapeMetres,
                compassDegrees: leg.compassDegrees,
                clinoDegrees: leg.clinoDegrees,
                declinationDegrees: declinationDegrees
            )
            return ReducedLeg(
                fromStation: leg.fromStation,
                toStation: leg.toStation,
                dx: r.dx,
                dy: r.dy,
                dz: r.dz,
                length: r.length
            )
        }
    }

    public static func stationCoordinates(from legs: [ReducedLeg], origin: String? = nil) -> [String: CartesianPoint] {
        guard !legs.isEmpty else { return [:] }
        var coords: [String: CartesianPoint] = [:]
        let start = origin ?? legs[0].fromStation
        coords[start] = CartesianPoint(x: 0, y: 0, z: 0)
        var pending = legs
        var safety = 0
        while !pending.isEmpty && safety < legs.count * legs.count + 2 {
            safety += 1
            var progressed = false
            var next: [ReducedLeg] = []
            for leg in pending {
                if let from = coords[leg.fromStation] {
                    coords[leg.toStation] = CartesianPoint(
                        x: from.x + leg.dx,
                        y: from.y + leg.dy,
                        z: from.z + leg.dz
                    )
                    progressed = true
                } else if let to = coords[leg.toStation] {
                    coords[leg.fromStation] = CartesianPoint(
                        x: to.x - leg.dx,
                        y: to.y - leg.dy,
                        z: to.z - leg.dz
                    )
                    progressed = true
                } else {
                    next.append(leg)
                }
            }
            if !progressed { break }
            pending = next
        }
        return coords
    }

    /// Finds a simple cycle using DFS on an undirected station graph.
    public static func findLoops(legs: [ReducedLeg]) -> [[String]] {
        var adjacency: [String: Set<String>] = [:]
        for leg in legs {
            adjacency[leg.fromStation, default: []].insert(leg.toStation)
            adjacency[leg.toStation, default: []].insert(leg.fromStation)
        }
        var loops: [[String]] = []
        var visited: Set<String> = []

        func dfs(node: String, parent: String?, path: [String]) {
            visited.insert(node)
            for neighbor in adjacency[node, default: []] where neighbor != parent {
                if let index = path.firstIndex(of: neighbor) {
                    let cycle = Array(path[index...]) + [neighbor]
                    if cycle.count >= 4 {
                        let normalized = normalizeCycle(Array(cycle.dropLast()))
                        if !loops.contains(normalized) {
                            loops.append(normalized)
                        }
                    }
                } else if !visited.contains(neighbor) {
                    dfs(node: neighbor, parent: node, path: path + [neighbor])
                }
            }
        }

        for station in adjacency.keys.sorted() where !visited.contains(station) {
            dfs(node: station, parent: nil, path: [station])
        }
        return loops
    }

    public static func closeLoop(legs: [ReducedLeg], loopStations: [String]) throws -> LoopClosureResult {
        guard loopStations.count >= 3 else {
            throw CaveError.invalidSurvey("Loop needs at least three stations.")
        }
        let ordered = loopStations + [loopStations[0]]
        var loopLegs: [ReducedLeg] = []
        for index in 0..<(ordered.count - 1) {
            let a = ordered[index]
            let b = ordered[index + 1]
            guard let leg = legs.first(where: {
                ($0.fromStation == a && $0.toStation == b) || ($0.fromStation == b && $0.toStation == a)
            }) else {
                throw CaveError.invalidSurvey("Missing leg between \(a) and \(b).")
            }
            if leg.fromStation == a {
                loopLegs.append(leg)
            } else {
                loopLegs.append(
                    ReducedLeg(
                        fromStation: a,
                        toStation: b,
                        dx: -leg.dx,
                        dy: -leg.dy,
                        dz: -leg.dz,
                        length: leg.length
                    )
                )
            }
        }

        let mx = loopLegs.reduce(0.0) { $0 + $1.dx }
        let my = loopLegs.reduce(0.0) { $0 + $1.dy }
        let mz = loopLegs.reduce(0.0) { $0 + $1.dz }
        let misLen = sqrt(mx * mx + my * my + mz * mz)
        let total = loopLegs.reduce(0.0) { $0 + $1.length }
        guard total > 0 else {
            throw CaveError.invalidSurvey("Loop length is zero.")
        }

        let corrected = loopLegs.map { leg in
            let share = leg.length / total
            return ReducedLeg(
                fromStation: leg.fromStation,
                toStation: leg.toStation,
                dx: leg.dx - mx * share,
                dy: leg.dy - my * share,
                dz: leg.dz - mz * share,
                length: leg.length
            )
        }

        return LoopClosureResult(
            loopStations: loopStations,
            misclosureX: mx,
            misclosureY: my,
            misclosureZ: mz,
            misclosureLength: misLen,
            totalLoopLength: total,
            correctedLegs: corrected,
            relativeError: misLen / total
        )
    }

    public static func backsightDiscrepancy(
        foresightCompass: Double,
        foresightClino: Double,
        backsightCompass: Double,
        backsightClino: Double
    ) -> (compassDelta: Double, clinoDelta: Double) {
        let expectedBack = fmod(foresightCompass + 180, 360)
        var compassDelta = abs(expectedBack - backsightCompass)
        if compassDelta > 180 { compassDelta = 360 - compassDelta }
        let clinoDelta = abs(foresightClino + backsightClino)
        return (compassDelta, clinoDelta)
    }

    public static func bcraGrade(
        compassPrecision: Double,
        clinoPrecision: Double,
        usesBacksights: Bool,
        instrumentSurvey: Bool
    ) -> String {
        if instrumentSurvey && compassPrecision <= 1 && clinoPrecision <= 1 && usesBacksights {
            return "5c"
        }
        if instrumentSurvey && compassPrecision <= 2 {
            return "5b"
        }
        if instrumentSurvey {
            return "5a"
        }
        if usesBacksights {
            return "4b"
        }
        return "3b"
    }

    public static func totalLength(_ legs: [SurveyLeg]) -> Double {
        legs.reduce(0) { $0 + max(0, $1.tapeMetres) }
    }

    public static func verticalRange(coords: [String: CartesianPoint]) -> Double {
        guard let minZ = coords.values.map(\.z).min(), let maxZ = coords.values.map(\.z).max() else {
            return 0
        }
        return maxZ - minZ
    }

    public static func depthProfile(coords: [String: CartesianPoint], path: [String]) -> [(station: String, depth: Double)] {
        path.compactMap { name in
            guard let point = coords[name] else { return nil }
            return (name, -point.z)
        }
    }

    public static func ropeRequirement(depthMetres: Double, rebelays: Int, knotAllowance: Double = 5) -> Double {
        max(0, depthMetres) + Double(max(0, rebelays)) * 8 + knotAllowance
    }

    public static func surveyRate(metres: Double, hours: Double) -> Double {
        guard hours > 0 else { return 0 }
        return metres / hours
    }

    private static func normalizeCycle(_ stations: [String]) -> [String] {
        guard let minIndex = stations.indices.min(by: { stations[$0] < stations[$1] }) else {
            return stations
        }
        let rotated = Array(stations[minIndex...]) + Array(stations[..<minIndex])
        let reversed = Array(rotated.reversed())
        let revNorm: [String]
        if let idx = reversed.indices.min(by: { reversed[$0] < reversed[$1] }) {
            revNorm = Array(reversed[idx...]) + Array(reversed[..<idx])
        } else {
            revNorm = reversed
        }
        return rotated.lexicographicallyPrecedes(revNorm) ? rotated : revNorm
    }
}
