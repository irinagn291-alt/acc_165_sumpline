import Foundation

@MainActor
final class SumContainer {
    let store: CaveDataStore
    let caveRepository: CaveRepository
    let tripRepository: TripRepository
    let stationRepository: StationRepository
    let legRepository: LegRepository
    let splayRepository: SplayRepository
    let instrumentRepository: InstrumentRepository
    let pitchRepository: PitchRepository
    let equipmentRepository: EquipmentRepository
    let preferencesRepository: CavePreferencesRepository
    let exporter: SurvexExporter
    let seeder: CaveSeeder

    init(store: CaveDataStore) {
        self.store = store
        self.caveRepository = CoreDataCaveRepository(store: store)
        self.tripRepository = CoreDataTripRepository(store: store)
        self.stationRepository = CoreDataStationRepository(store: store)
        self.legRepository = CoreDataLegRepository(store: store)
        self.splayRepository = CoreDataSplayRepository(store: store)
        self.instrumentRepository = CoreDataInstrumentRepository(store: store)
        self.pitchRepository = CoreDataPitchRepository(store: store)
        self.equipmentRepository = CoreDataEquipmentRepository(store: store)
        self.preferencesRepository = CoreDataCavePreferencesRepository(store: store)
        self.exporter = SurvexExporter(
            caves: caveRepository,
            trips: tripRepository,
            legs: legRepository,
            preferences: preferencesRepository
        )
        self.seeder = CaveSeeder(
            caves: caveRepository,
            trips: tripRepository,
            stations: stationRepository,
            legs: legRepository,
            splays: splayRepository,
            instruments: instrumentRepository,
            pitches: pitchRepository,
            equipment: equipmentRepository
        )
    }

    #if DEBUG
    static func preview() -> SumContainer {
        SumContainer(store: try! CaveDataStore(location: .inMemory))
    }
    #endif

    var computeStats: ComputeSurveyStatsUseCase {
        ComputeSurveyStatsUseCase(
            caves: caveRepository,
            trips: tripRepository,
            legs: legRepository,
            pitches: pitchRepository
        )
    }

    var surveyDigest: BuildSurveyDigestUseCase {
        BuildSurveyDigestUseCase(
            caves: caveRepository,
            trips: tripRepository,
            legs: legRepository,
            preferences: preferencesRepository
        )
    }

    func buildDigest(caveID: UUID?) async throws -> SurveyDigest {
        try await surveyDigest(caveID: caveID)
    }
}
