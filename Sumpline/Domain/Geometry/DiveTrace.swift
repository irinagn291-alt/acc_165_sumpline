import Foundation

/// A sample on a trip's time-against-depth trace. `depthMetres` is positive downwards.
public struct DiveSample: Equatable, Sendable {
    public var hours: Double
    public var depthMetres: Double

    public init(hours: Double, depthMetres: Double) {
        self.hours = hours
        self.depthMetres = depthMetres
    }
}

/// Reads a trip's legs as a dive-profile style trace: surveyed length becomes elapsed time.
public enum DiveTrace {
    public static func samples(
        legs: [ReducedLeg],
        startDepthMetres: Double,
        durationHours: Double
    ) -> [DiveSample] {
        guard !legs.isEmpty else { return [] }
        let total = legs.reduce(0.0) { $0 + $1.length }
        guard total > 0, durationHours > 0 else {
            return [DiveSample(hours: 0, depthMetres: startDepthMetres)]
        }

        var samples = [DiveSample(hours: 0, depthMetres: startDepthMetres)]
        var travelled = 0.0
        var depth = startDepthMetres
        for leg in legs {
            travelled += leg.length
            depth -= leg.dz
            samples.append(DiveSample(hours: durationHours * travelled / total, depthMetres: depth))
        }
        return samples
    }

    public static func deepestMetres(_ samples: [DiveSample]) -> Double {
        samples.map(\.depthMetres).max() ?? 0
    }

    public static func spanHours(_ traces: [[DiveSample]]) -> Double {
        traces.compactMap { $0.map(\.hours).max() }.max() ?? 0
    }

    /// Index of the trace passing closest to a probe in normalised trace space.
    public static func nearestTraceIndex(
        to probe: DiveSample,
        traces: [[DiveSample]],
        hourSpan: Double,
        depthSpan: Double
    ) -> Int? {
        guard hourSpan > 0, depthSpan > 0 else { return nil }
        var best: Int?
        var bestDistance = Double.greatestFiniteMagnitude
        for (index, trace) in traces.enumerated() {
            for sample in trace {
                let dh = (sample.hours - probe.hours) / hourSpan
                let dd = (sample.depthMetres - probe.depthMetres) / depthSpan
                let distance = dh * dh + dd * dd
                if distance < bestDistance {
                    bestDistance = distance
                    best = index
                }
            }
        }
        return best
    }
}
