import XCTest
@testable import Sumpline

final class CaveRepositoryTests: XCTestCase {
    private var store: CaveDataStore!
    private var caves: CoreDataCaveRepository!
    private var trips: CoreDataTripRepository!
    private var stations: CoreDataStationRepository!
    private var legs: CoreDataLegRepository!
    private var splays: CoreDataSplayRepository!
    private var instruments: CoreDataInstrumentRepository!
    private var pitches: CoreDataPitchRepository!
    private var equipment: CoreDataEquipmentRepository!
    private var preferences: CoreDataCavePreferencesRepository!

    override func setUp() async throws {
        store = try CaveDataStore(location: .inMemory)
        caves = CoreDataCaveRepository(store: store)
        trips = CoreDataTripRepository(store: store)
        stations = CoreDataStationRepository(store: store)
        legs = CoreDataLegRepository(store: store)
        splays = CoreDataSplayRepository(store: store)
        instruments = CoreDataInstrumentRepository(store: store)
        pitches = CoreDataPitchRepository(store: store)
        equipment = CoreDataEquipmentRepository(store: store)
        preferences = CoreDataCavePreferencesRepository(store: store)
    }

    func test_givenCave_whenSaved_thenFetched() async throws {
        try await caves.save(CaveRecord(name: "Pot", region: "Dales"))
        let cavesAll = try await caves.fetchAll()
        XCTAssertEqual(cavesAll.first?.name, "Pot")
    }

    func test_givenCave_whenDeleted_thenGone() async throws {
        let cave = CaveRecord(name: "X", region: "Y")
        try await caves.save(cave)
        try await caves.delete(id: cave.id)
        let cavesLeft = try await caves.fetchAll()
        XCTAssertTrue(cavesLeft.isEmpty)
    }

    func test_givenTrip_whenSaved_thenRoundTrips() async throws {
        let caveID = UUID()
        try await trips.save(SurveyTrip(caveId: caveID, title: "T1", startedAt: .now, durationHours: 5, surveyorNames: ["A", "B"], grade: "5b"))
        let tripsAll = try await trips.fetchAll()
        XCTAssertEqual(tripsAll.first?.surveyorNames.count, 2)
    }

    func test_givenStationAndLeg_whenSaved_thenLinkedByName() async throws {
        let caveID = UUID()
        try await stations.save(SurveyStation(caveId: caveID, name: "A1"))
        let tripID = UUID()
        try await legs.save(SurveyLeg(tripId: tripID, fromStation: "A1", toStation: "A2", tapeMetres: 12, compassDegrees: 90, clinoDegrees: -5, backsightCompass: 270, backsightClino: 5))
        let legsAll = try await legs.fetchAll()
        XCTAssertEqual(legsAll.first?.backsightCompass, 270)
    }

    func test_givenSplay_whenSaved_thenFetched() async throws {
        try await splays.save(SurveySplay(tripId: UUID(), fromStation: "A1", tapeMetres: 2, compassDegrees: 10, clinoDegrees: 0))
        let splaysAll = try await splays.fetchAll()
        XCTAssertEqual(splaysAll.count, 1)
    }

    func test_givenInstrument_whenSaved_thenFetched() async throws {
        try await instruments.save(SurveyInstrumentSet(name: "Kit", declinationDegrees: -1))
        let instrumentsAll = try await instruments.fetchAll()
        XCTAssertEqual(instrumentsAll.first?.declinationDegrees ?? 0, -1, accuracy: 0.001)
    }

    func test_givenPitch_whenSaved_thenFetched() async throws {
        try await pitches.save(SurveyPitch(caveId: UUID(), name: "P1", depthMetres: 20, ropeMetres: 30, anchors: 2, rebelays: 1))
        let pitchesAll = try await pitches.fetchAll()
        XCTAssertEqual(pitchesAll.first?.rebelays, 1)
    }

    func test_givenEquipment_whenToggled_thenPersists() async throws {
        var item = SurveyEquipmentItem(name: "Tape", category: "Survey", isPacked: false)
        try await equipment.save(item)
        item.isPacked = true
        try await equipment.save(item)
        let equipmentAll = try await equipment.fetchAll()
        XCTAssertTrue(equipmentAll.first?.isPacked == true)
    }

    func test_givenPreferences_whenLoad_thenDefaults() async throws {
        let prefs = try await preferences.load()
        XCTAssertEqual(prefs.lengthUnit, "m")
        XCTAssertTrue(prefs.showBacksights)
    }

    func test_givenPreferences_whenSave_thenRoundTrip() async throws {
        var prefs = try await preferences.load()
        prefs.declinationDegrees = -2.5
        try await preferences.save(prefs)
        let prefsLoaded = try await preferences.load()
        XCTAssertEqual(prefsLoaded.declinationDegrees, -2.5, accuracy: 0.001)
    }

    func test_givenEmptyStore_whenSeed_thenCreatesMisclosedLoop() async throws {
        let seeder = CaveSeeder(
            caves: caves, trips: trips, stations: stations, legs: legs,
            splays: splays, instruments: instruments, pitches: pitches, equipment: equipment
        )
        try await seeder.seedIfEmpty()
        try await seeder.seedIfEmpty()
        let allLegs = try await legs.fetchAll()
        let caveCount = try await caves.fetchAll().count
        XCTAssertGreaterThanOrEqual(caveCount, 2)
        XCTAssertGreaterThanOrEqual(allLegs.count, 4)
        let closures = try CloseSurveyLoopsUseCase()(legs: allLegs)
        XCTAssertFalse(closures.isEmpty)
        XCTAssertGreaterThan(closures.first?.misclosureLength ?? 0, 0.1)
    }

    func test_givenSeed_whenExportSVX_thenContainsBegin() async throws {
        let seeder = CaveSeeder(
            caves: caves, trips: trips, stations: stations, legs: legs,
            splays: splays, instruments: instruments, pitches: pitches, equipment: equipment
        )
        try await seeder.seedIfEmpty()
        let text = try await SurvexExporter(caves: caves, trips: trips, legs: legs, preferences: preferences).exportSVX()
        XCTAssertTrue(text.contains("*begin"))
        XCTAssertTrue(text.contains("*data normal"))
    }

    func test_givenSeed_whenStats_thenPopulated() async throws {
        let seeder = CaveSeeder(
            caves: caves, trips: trips, stations: stations, legs: legs,
            splays: splays, instruments: instruments, pitches: pitches, equipment: equipment
        )
        try await seeder.seedIfEmpty()
        let stats = try await ComputeSurveyStatsUseCase(caves: caves, trips: trips, legs: legs, pitches: pitches)()
        XCTAssertFalse(stats.lengthPerTrip.isEmpty)
        XCTAssertGreaterThan(stats.depthRecord, 0)
        XCTAssertFalse(stats.passageBearings.isEmpty)
    }

    func test_givenReference_whenCounted_thenSixteen() {
        XCTAssertEqual(CaveReferenceLibrary.entries.count, 16)
    }

    func test_givenDeleteTripStationLeg_whenExists_thenRemoved() async throws {
        let trip = SurveyTrip(caveId: UUID(), title: "t", startedAt: .now, durationHours: 1, surveyorNames: [], grade: "5a")
        try await trips.save(trip)
        try await trips.delete(id: trip.id)
        let tripsLeft = try await trips.fetchAll()
        XCTAssertTrue(tripsLeft.isEmpty)

        let station = SurveyStation(caveId: UUID(), name: "Z")
        try await stations.save(station)
        try await stations.delete(id: station.id)
        let stationsLeft = try await stations.fetchAll()
        XCTAssertTrue(stationsLeft.isEmpty)

        let leg = SurveyLeg(tripId: UUID(), fromStation: "A", toStation: "B", tapeMetres: 1, compassDegrees: 0, clinoDegrees: 0)
        try await legs.save(leg)
        try await legs.delete(id: leg.id)
        let legsLeft = try await legs.fetchAll()
        XCTAssertTrue(legsLeft.isEmpty)
    }

    func test_givenDeleteSplayInstrumentPitchEquipment_whenExists_thenRemoved() async throws {
        let s = SurveySplay(tripId: UUID(), fromStation: "A", tapeMetres: 1, compassDegrees: 0, clinoDegrees: 0)
        try await splays.save(s); try await splays.delete(id: s.id)
        let i = SurveyInstrumentSet(name: "i", declinationDegrees: 0)
        try await instruments.save(i); try await instruments.delete(id: i.id)
        let p = SurveyPitch(caveId: UUID(), name: "p", depthMetres: 1, ropeMetres: 2, anchors: 1, rebelays: 0)
        try await pitches.save(p); try await pitches.delete(id: p.id)
        let e = SurveyEquipmentItem(name: "e", category: "c")
        try await equipment.save(e); try await equipment.delete(id: e.id)
        let sLeft = try await splays.fetchAll()
        let iLeft = try await instruments.fetchAll()
        let pLeft = try await pitches.fetchAll()
        let eLeft = try await equipment.fetchAll()
        XCTAssertTrue(sLeft.isEmpty)
        XCTAssertTrue(iLeft.isEmpty)
        XCTAssertTrue(pLeft.isEmpty)
        XCTAssertTrue(eLeft.isEmpty)
    }

    func test_givenCloseUseCase_whenLoopLegs_thenReturnsResult() throws {
        let trip = UUID()
        let surveyLegs = [
            SurveyLeg(tripId: trip, fromStation: "A", toStation: "B", tapeMetres: 10, compassDegrees: 0, clinoDegrees: 0),
            SurveyLeg(tripId: trip, fromStation: "B", toStation: "C", tapeMetres: 10, compassDegrees: 90, clinoDegrees: 0),
            SurveyLeg(tripId: trip, fromStation: "C", toStation: "D", tapeMetres: 10, compassDegrees: 180, clinoDegrees: 0),
            SurveyLeg(tripId: trip, fromStation: "D", toStation: "A", tapeMetres: 9, compassDegrees: 270, clinoDegrees: 0)
        ]
        let results = try CloseSurveyLoopsUseCase()(legs: surveyLegs)
        XCTAssertFalse(results.isEmpty)
        XCTAssertGreaterThan(results[0].misclosureLength, 0)
    }

    func test_givenEmptyExport_whenNoCaves_thenComment() async throws {
        let text = try await SurvexExporter(caves: caves, trips: trips, legs: legs, preferences: preferences).exportSVX()
        XCTAssertTrue(text.contains("Empty") || text.contains(";"))
    }
}
