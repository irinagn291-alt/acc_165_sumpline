import Foundation

public struct CloseSurveyLoopsUseCase: Sendable {
    public init() {}

    public func callAsFunction(legs: [SurveyLeg], declinationDegrees: Double = 0) throws -> [LoopClosureResult] {
        let reduced = SurveyMath.reduceLegs(legs, declinationDegrees: declinationDegrees)
        let loops = SurveyMath.findLoops(legs: reduced)
        return try loops.map { try SurveyMath.closeLoop(legs: reduced, loopStations: $0) }
    }
}

public struct ComputeSurveyStatsUseCase: Sendable {
    private let caves: CaveRepository
    private let trips: TripRepository
    private let legs: LegRepository
    private let pitches: PitchRepository

    public init(caves: CaveRepository, trips: TripRepository, legs: LegRepository, pitches: PitchRepository) {
        self.caves = caves
        self.trips = trips
        self.legs = legs
        self.pitches = pitches
    }

    public func callAsFunction() async throws -> SurveyStatsSnapshot {
        let allTrips = try await trips.fetchAll()
        let allLegs = try await legs.fetchAll()
        let allPitches = try await pitches.fetchAll()
        _ = try await caves.fetchAll()

        var lengthPerTrip: [String: Double] = [:]
        var lengthPerYear: [Int: Double] = [:]
        var gradeDistribution: [String: Int] = [:]
        var totalMetres = 0.0
        var totalHours = 0.0
        let calendar = Calendar.current

        for trip in allTrips {
            let tripLegs = allLegs.filter { $0.tripId == trip.id }
            let length = SurveyMath.totalLength(tripLegs)
            lengthPerTrip[trip.title] = length
            let year = calendar.component(.year, from: trip.startedAt)
            lengthPerYear[year, default: 0] += length
            gradeDistribution[trip.grade, default: 0] += 1
            totalMetres += length
            totalHours += trip.durationHours
        }

        let closures = try CloseSurveyLoopsUseCase()(legs: allLegs)
        let errors = closures.map(\.misclosureLength)
        let meanError = errors.isEmpty ? 0 : errors.reduce(0, +) / Double(errors.count)
        let depth = allPitches.map(\.depthMetres).max() ?? 0
        let bearings = allLegs.map(\.compassDegrees)

        return SurveyStatsSnapshot(
            lengthPerTrip: lengthPerTrip,
            lengthPerYear: lengthPerYear,
            meanClosureError: meanError,
            gradeDistribution: gradeDistribution,
            depthRecord: depth,
            surveyRateMetresPerHour: SurveyMath.surveyRate(metres: totalMetres, hours: totalHours),
            passageBearings: bearings,
            closureErrors: errors
        )
    }
}
