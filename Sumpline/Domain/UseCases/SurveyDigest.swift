import Foundation

/// Everything the drawing screens need about one cave, reduced once and shared.
public struct SurveyDigest: Equatable, Sendable {
    public var cave: CaveRecord?
    public var trips: [SurveyTrip]
    public var legs: [SurveyLeg]
    public var reduced: [ReducedLeg]
    public var coordinates: [String: CartesianPoint]
    public var mainLine: [SectionNode]
    public var branches: [SectionBranch]

    public static let empty = SurveyDigest(
        cave: nil,
        trips: [],
        legs: [],
        reduced: [],
        coordinates: [:],
        mainLine: [],
        branches: []
    )

    public init(
        cave: CaveRecord?,
        trips: [SurveyTrip],
        legs: [SurveyLeg],
        reduced: [ReducedLeg],
        coordinates: [String: CartesianPoint],
        mainLine: [SectionNode],
        branches: [SectionBranch]
    ) {
        self.cave = cave
        self.trips = trips
        self.legs = legs
        self.reduced = reduced
        self.coordinates = coordinates
        self.mainLine = mainLine
        self.branches = branches
    }

    public var totalLengthMetres: Double {
        SurveyMath.totalLength(legs)
    }

    public var deepestMetres: Double {
        mainLine.map(\.depthMetres).max() ?? 0
    }

    public var stationNames: [String] {
        coordinates.keys.sorted()
    }

    public var terminus: SectionNode? {
        mainLine.last
    }

    /// "15 legs · −90.2 m", the subtitle the prototype shows under the cave name.
    public var banner: String {
        guard !legs.isEmpty else { return "No legs surveyed" }
        return String(format: "%d legs · \u{2212}%.1f m", legs.count, deepestMetres)
    }

    public func legs(inTrip tripID: UUID) -> [SurveyLeg] {
        legs.filter { $0.tripId == tripID }
    }

    public func reducedLegs(inTrip tripID: UUID) -> [ReducedLeg] {
        zip(legs, reduced).filter { $0.0.tripId == tripID }.map(\.1)
    }

    public func depthMetres(of station: String) -> Double {
        if let node = mainLine.first(where: { $0.station == station }) {
            return node.depthMetres
        }
        for branch in branches {
            if let node = branch.nodes.first(where: { $0.station == station }) {
                return node.depthMetres
            }
        }
        return 0
    }
}

/// Assembles a cave's digest: legs of that cave's trips, reduced with the stored declination.
public struct BuildSurveyDigestUseCase: Sendable {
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

    public func callAsFunction(caveID: UUID?) async throws -> SurveyDigest {
        let allCaves = try await caves.fetchAll().sorted { $0.name < $1.name }
        let cave = caveID.flatMap { id in allCaves.first { $0.id == id } }
            ?? allCaves.first(where: { $0.name == "Marble Sink" })
            ?? allCaves.sorted(by: { $0.name < $1.name }).last
        guard let cave else { return .empty }

        let declination = (try? await preferences.load().declinationDegrees) ?? 0
        let caveTrips = try await trips.fetchAll()
            .filter { $0.caveId == cave.id }
            .sorted { $0.startedAt < $1.startedAt }
        let tripIDs = Set(caveTrips.map(\.id))
        let caveLegs = try await legs.fetchAll().filter { tripIDs.contains($0.tripId) }

        return Self.assemble(cave: cave, trips: caveTrips, legs: caveLegs, declinationDegrees: declination)
    }

    /// Pure assembly, so the section geometry can be exercised without a store.
    public static func assemble(
        cave: CaveRecord?,
        trips: [SurveyTrip],
        legs: [SurveyLeg],
        declinationDegrees: Double
    ) -> SurveyDigest {
        let reduced = SurveyMath.reduceLegs(legs, declinationDegrees: declinationDegrees)
        let coordinates = SurveyMath.stationCoordinates(from: reduced)
        let mainLine = SectionTraverse.mainLine(legs: reduced, coordinates: coordinates)
        let branches = SectionTraverse.branches(legs: reduced, coordinates: coordinates, mainLine: mainLine)
        return SurveyDigest(
            cave: cave,
            trips: trips,
            legs: legs,
            reduced: reduced,
            coordinates: coordinates,
            mainLine: mainLine,
            branches: branches
        )
    }
}
