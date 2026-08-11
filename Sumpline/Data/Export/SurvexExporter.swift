import Foundation

public struct SurvexExporter: Sendable {
    private let caves: CaveRepository
    private let trips: TripRepository
    private let legs: LegRepository
    private let preferences: CavePreferencesRepository

    public init(
        caves: CaveRepository,
        trips: TripRepository,
        legs: LegRepository,
        preferences: CavePreferencesRepository
    ) {
        self.caves = caves
        self.trips = trips
        self.legs = legs
        self.preferences = preferences
    }

    public func exportSVX(caveId: UUID? = nil) async throws -> String {
        let prefs = try await preferences.load()
        let allCaves = try await caves.fetchAll()
        let selected = caveId.flatMap { id in allCaves.first(where: { $0.id == id }) } ?? allCaves.first
        guard let cave = selected else {
            return "; Empty Sumpline export\n"
        }
        let allTrips = try await trips.fetchAll().filter { $0.caveId == cave.id }
        let allLegs = try await legs.fetchAll()
        var lines: [String] = [
            "; Survex-style export from Sumpline",
            "*begin \(sanitize(cave.name))",
            "*units length metres",
            "*units compass degrees",
            "*units clino degrees",
            String(format: "*calibrate declination %.2f", prefs.declinationDegrees),
            "*data normal from to tape compass clino"
        ]
        for trip in allTrips.sorted(by: { $0.startedAt < $1.startedAt }) {
            lines.append("; Trip: \(trip.title) grade \(trip.grade)")
            let tripLegs = allLegs.filter { $0.tripId == trip.id }
            for leg in tripLegs {
                lines.append(
                    String(
                        format: "%@ %@ %.2f %.1f %.1f",
                        leg.fromStation,
                        leg.toStation,
                        leg.tapeMetres,
                        leg.compassDegrees,
                        leg.clinoDegrees
                    )
                )
            }
        }
        lines.append("*end \(sanitize(cave.name))")
        return lines.joined(separator: "\n")
    }

    private func sanitize(_ name: String) -> String {
        name.replacingOccurrences(of: " ", with: "_")
    }
}
