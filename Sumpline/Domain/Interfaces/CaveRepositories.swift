import Foundation

public protocol CaveRepository: Sendable {
    func fetchAll() async throws -> [CaveRecord]
    func save(_ cave: CaveRecord) async throws
    func delete(id: UUID) async throws
}

public protocol TripRepository: Sendable {
    func fetchAll() async throws -> [SurveyTrip]
    func save(_ trip: SurveyTrip) async throws
    func delete(id: UUID) async throws
}

public protocol StationRepository: Sendable {
    func fetchAll() async throws -> [SurveyStation]
    func save(_ station: SurveyStation) async throws
    func delete(id: UUID) async throws
}

public protocol LegRepository: Sendable {
    func fetchAll() async throws -> [SurveyLeg]
    func save(_ leg: SurveyLeg) async throws
    func delete(id: UUID) async throws
}

public protocol SplayRepository: Sendable {
    func fetchAll() async throws -> [SurveySplay]
    func save(_ splay: SurveySplay) async throws
    func delete(id: UUID) async throws
}

public protocol InstrumentRepository: Sendable {
    func fetchAll() async throws -> [SurveyInstrumentSet]
    func save(_ set: SurveyInstrumentSet) async throws
    func delete(id: UUID) async throws
}

public protocol PitchRepository: Sendable {
    func fetchAll() async throws -> [SurveyPitch]
    func save(_ pitch: SurveyPitch) async throws
    func delete(id: UUID) async throws
}

public protocol EquipmentRepository: Sendable {
    func fetchAll() async throws -> [SurveyEquipmentItem]
    func save(_ item: SurveyEquipmentItem) async throws
    func delete(id: UUID) async throws
}

public protocol CavePreferencesRepository: Sendable {
    func load() async throws -> SurveyPreferences
    func save(_ preferences: SurveyPreferences) async throws
}
