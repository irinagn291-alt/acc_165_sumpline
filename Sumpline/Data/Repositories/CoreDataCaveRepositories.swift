import CoreData
import Foundation

private enum CaveMap {
    static func cave(_ e: CaveRecordEntity) -> CaveRecord {
        CaveRecord(id: e.id, name: e.name, region: e.region, notes: e.notes)
    }
    static func apply(_ m: CaveRecord, to e: CaveRecordEntity) {
        e.id = m.id; e.name = m.name; e.region = m.region; e.notes = m.notes
    }
    static func trip(_ e: SurveyTripEntity) -> SurveyTrip {
        SurveyTrip(
            id: e.id, caveId: e.caveId, title: e.title, startedAt: e.startedAt, durationHours: e.durationHours,
            surveyorNames: e.surveyorNamesCSV.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty },
            grade: e.grade
        )
    }
    static func apply(_ m: SurveyTrip, to e: SurveyTripEntity) {
        e.id = m.id; e.caveId = m.caveId; e.title = m.title; e.startedAt = m.startedAt
        e.durationHours = m.durationHours; e.surveyorNamesCSV = m.surveyorNames.joined(separator: ","); e.grade = m.grade
    }
    static func station(_ e: SurveyStationEntity) -> SurveyStation {
        SurveyStation(id: e.id, caveId: e.caveId, name: e.name, comment: e.comment)
    }
    static func apply(_ m: SurveyStation, to e: SurveyStationEntity) {
        e.id = m.id; e.caveId = m.caveId; e.name = m.name; e.comment = m.comment
    }
    static func leg(_ e: SurveyLegEntity) -> SurveyLeg {
        SurveyLeg(
            id: e.id, tripId: e.tripId, fromStation: e.fromStation, toStation: e.toStation,
            tapeMetres: e.tapeMetres, compassDegrees: e.compassDegrees, clinoDegrees: e.clinoDegrees,
            backsightCompass: e.backsightCompass?.doubleValue, backsightClino: e.backsightClino?.doubleValue,
            left: e.left, right: e.right, up: e.up, down: e.down
        )
    }
    static func apply(_ m: SurveyLeg, to e: SurveyLegEntity) {
        e.id = m.id; e.tripId = m.tripId; e.fromStation = m.fromStation; e.toStation = m.toStation
        e.tapeMetres = m.tapeMetres; e.compassDegrees = m.compassDegrees; e.clinoDegrees = m.clinoDegrees
        e.backsightCompass = m.backsightCompass.map { NSNumber(value: $0) }
        e.backsightClino = m.backsightClino.map { NSNumber(value: $0) }
        e.left = m.left; e.right = m.right; e.up = m.up; e.down = m.down
    }
    static func splay(_ e: SurveySplayEntity) -> SurveySplay {
        SurveySplay(id: e.id, tripId: e.tripId, fromStation: e.fromStation, tapeMetres: e.tapeMetres, compassDegrees: e.compassDegrees, clinoDegrees: e.clinoDegrees)
    }
    static func apply(_ m: SurveySplay, to e: SurveySplayEntity) {
        e.id = m.id; e.tripId = m.tripId; e.fromStation = m.fromStation
        e.tapeMetres = m.tapeMetres; e.compassDegrees = m.compassDegrees; e.clinoDegrees = m.clinoDegrees
    }
    static func instrument(_ e: SurveyInstrumentEntity) -> SurveyInstrumentSet {
        SurveyInstrumentSet(id: e.id, name: e.name, declinationDegrees: e.declinationDegrees, tapeCalibration: e.tapeCalibration, compassPrecision: e.compassPrecision, clinoPrecision: e.clinoPrecision)
    }
    static func apply(_ m: SurveyInstrumentSet, to e: SurveyInstrumentEntity) {
        e.id = m.id; e.name = m.name; e.declinationDegrees = m.declinationDegrees
        e.tapeCalibration = m.tapeCalibration; e.compassPrecision = m.compassPrecision; e.clinoPrecision = m.clinoPrecision
    }
    static func pitch(_ e: SurveyPitchEntity) -> SurveyPitch {
        SurveyPitch(id: e.id, caveId: e.caveId, name: e.name, depthMetres: e.depthMetres, ropeMetres: e.ropeMetres, anchors: Int(e.anchors), rebelays: Int(e.rebelays), deviations: Int(e.deviations), notes: e.notes)
    }
    static func apply(_ m: SurveyPitch, to e: SurveyPitchEntity) {
        e.id = m.id; e.caveId = m.caveId; e.name = m.name; e.depthMetres = m.depthMetres
        e.ropeMetres = m.ropeMetres; e.anchors = Int16(m.anchors); e.rebelays = Int16(m.rebelays)
        e.deviations = Int16(m.deviations); e.notes = m.notes
    }
    static func equipment(_ e: SurveyEquipmentEntity) -> SurveyEquipmentItem {
        SurveyEquipmentItem(id: e.id, name: e.name, category: e.category, isPacked: e.isPacked)
    }
    static func apply(_ m: SurveyEquipmentItem, to e: SurveyEquipmentEntity) {
        e.id = m.id; e.name = m.name; e.category = m.category; e.isPacked = m.isPacked
    }
    static func preferences(_ e: SurveyPreferencesEntity) -> SurveyPreferences {
        SurveyPreferences(declinationDegrees: e.declinationDegrees, lengthUnit: e.lengthUnit, showBacksights: e.showBacksights)
    }
    static func apply(_ m: SurveyPreferences, to e: SurveyPreferencesEntity) {
        e.declinationDegrees = m.declinationDegrees; e.lengthUnit = m.lengthUnit; e.showBacksights = m.showBacksights
    }
}

public final class CoreDataCaveRepository: CaveRepository, @unchecked Sendable {
    private let store: CaveDataStore
    public init(store: CaveDataStore) { self.store = store }

    public func fetchAll() async throws -> [CaveRecord] {
        try await store.perform { context in
            let request = NSFetchRequest<CaveRecordEntity>(entityName: CaveEntityName.cave)
            request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            return try context.fetch(request).map(CaveMap.cave)
        }
    }

    public func save(_ cave: CaveRecord) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<CaveRecordEntity>(entityName: CaveEntityName.cave)
            request.predicate = NSPredicate(format: "id == %@", cave.id as CVarArg)
            let entity = try context.fetch(request).first
                ?? CaveRecordEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.cave, in: context)!, insertInto: context)
            CaveMap.apply(cave, to: entity)
            try context.save()
        }
    }

    public func delete(id: UUID) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<CaveRecordEntity>(entityName: CaveEntityName.cave)
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            try context.fetch(request).forEach(context.delete)
            try context.save()
        }
    }
}

public final class CoreDataTripRepository: TripRepository, @unchecked Sendable {
    private let store: CaveDataStore
    public init(store: CaveDataStore) { self.store = store }

    public func fetchAll() async throws -> [SurveyTrip] {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyTripEntity>(entityName: CaveEntityName.trip)
            request.sortDescriptors = [NSSortDescriptor(key: "startedAt", ascending: false)]
            return try context.fetch(request).map(CaveMap.trip)
        }
    }

    public func save(_ trip: SurveyTrip) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyTripEntity>(entityName: CaveEntityName.trip)
            request.predicate = NSPredicate(format: "id == %@", trip.id as CVarArg)
            let entity = try context.fetch(request).first
                ?? SurveyTripEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.trip, in: context)!, insertInto: context)
            CaveMap.apply(trip, to: entity)
            try context.save()
        }
    }

    public func delete(id: UUID) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyTripEntity>(entityName: CaveEntityName.trip)
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            try context.fetch(request).forEach(context.delete)
            try context.save()
        }
    }
}

public final class CoreDataStationRepository: StationRepository, @unchecked Sendable {
    private let store: CaveDataStore
    public init(store: CaveDataStore) { self.store = store }

    public func fetchAll() async throws -> [SurveyStation] {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyStationEntity>(entityName: CaveEntityName.station)
            request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            return try context.fetch(request).map(CaveMap.station)
        }
    }

    public func save(_ station: SurveyStation) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyStationEntity>(entityName: CaveEntityName.station)
            request.predicate = NSPredicate(format: "id == %@", station.id as CVarArg)
            let entity = try context.fetch(request).first
                ?? SurveyStationEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.station, in: context)!, insertInto: context)
            CaveMap.apply(station, to: entity)
            try context.save()
        }
    }

    public func delete(id: UUID) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyStationEntity>(entityName: CaveEntityName.station)
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            try context.fetch(request).forEach(context.delete)
            try context.save()
        }
    }
}

public final class CoreDataLegRepository: LegRepository, @unchecked Sendable {
    private let store: CaveDataStore
    public init(store: CaveDataStore) { self.store = store }

    public func fetchAll() async throws -> [SurveyLeg] {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyLegEntity>(entityName: CaveEntityName.leg)
            request.sortDescriptors = [
                NSSortDescriptor(key: "fromStation", ascending: true),
                NSSortDescriptor(key: "toStation", ascending: true)
            ]
            return try context.fetch(request).map(CaveMap.leg)
        }
    }

    public func save(_ leg: SurveyLeg) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyLegEntity>(entityName: CaveEntityName.leg)
            request.predicate = NSPredicate(format: "id == %@", leg.id as CVarArg)
            let entity = try context.fetch(request).first
                ?? SurveyLegEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.leg, in: context)!, insertInto: context)
            CaveMap.apply(leg, to: entity)
            try context.save()
        }
    }

    public func delete(id: UUID) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyLegEntity>(entityName: CaveEntityName.leg)
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            try context.fetch(request).forEach(context.delete)
            try context.save()
        }
    }
}

public final class CoreDataSplayRepository: SplayRepository, @unchecked Sendable {
    private let store: CaveDataStore
    public init(store: CaveDataStore) { self.store = store }

    public func fetchAll() async throws -> [SurveySplay] {
        try await store.perform { context in
            let request = NSFetchRequest<SurveySplayEntity>(entityName: CaveEntityName.splay)
            return try context.fetch(request).map(CaveMap.splay)
        }
    }

    public func save(_ splay: SurveySplay) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveySplayEntity>(entityName: CaveEntityName.splay)
            request.predicate = NSPredicate(format: "id == %@", splay.id as CVarArg)
            let entity = try context.fetch(request).first
                ?? SurveySplayEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.splay, in: context)!, insertInto: context)
            CaveMap.apply(splay, to: entity)
            try context.save()
        }
    }

    public func delete(id: UUID) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveySplayEntity>(entityName: CaveEntityName.splay)
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            try context.fetch(request).forEach(context.delete)
            try context.save()
        }
    }
}

public final class CoreDataInstrumentRepository: InstrumentRepository, @unchecked Sendable {
    private let store: CaveDataStore
    public init(store: CaveDataStore) { self.store = store }

    public func fetchAll() async throws -> [SurveyInstrumentSet] {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyInstrumentEntity>(entityName: CaveEntityName.instrument)
            return try context.fetch(request).map(CaveMap.instrument)
        }
    }

    public func save(_ set: SurveyInstrumentSet) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyInstrumentEntity>(entityName: CaveEntityName.instrument)
            request.predicate = NSPredicate(format: "id == %@", set.id as CVarArg)
            let entity = try context.fetch(request).first
                ?? SurveyInstrumentEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.instrument, in: context)!, insertInto: context)
            CaveMap.apply(set, to: entity)
            try context.save()
        }
    }

    public func delete(id: UUID) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyInstrumentEntity>(entityName: CaveEntityName.instrument)
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            try context.fetch(request).forEach(context.delete)
            try context.save()
        }
    }
}

public final class CoreDataPitchRepository: PitchRepository, @unchecked Sendable {
    private let store: CaveDataStore
    public init(store: CaveDataStore) { self.store = store }

    public func fetchAll() async throws -> [SurveyPitch] {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyPitchEntity>(entityName: CaveEntityName.pitch)
            request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            return try context.fetch(request).map(CaveMap.pitch)
        }
    }

    public func save(_ pitch: SurveyPitch) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyPitchEntity>(entityName: CaveEntityName.pitch)
            request.predicate = NSPredicate(format: "id == %@", pitch.id as CVarArg)
            let entity = try context.fetch(request).first
                ?? SurveyPitchEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.pitch, in: context)!, insertInto: context)
            CaveMap.apply(pitch, to: entity)
            try context.save()
        }
    }

    public func delete(id: UUID) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyPitchEntity>(entityName: CaveEntityName.pitch)
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            try context.fetch(request).forEach(context.delete)
            try context.save()
        }
    }
}

public final class CoreDataEquipmentRepository: EquipmentRepository, @unchecked Sendable {
    private let store: CaveDataStore
    public init(store: CaveDataStore) { self.store = store }

    public func fetchAll() async throws -> [SurveyEquipmentItem] {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyEquipmentEntity>(entityName: CaveEntityName.equipment)
            request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            return try context.fetch(request).map(CaveMap.equipment)
        }
    }

    public func save(_ item: SurveyEquipmentItem) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyEquipmentEntity>(entityName: CaveEntityName.equipment)
            request.predicate = NSPredicate(format: "id == %@", item.id as CVarArg)
            let entity = try context.fetch(request).first
                ?? SurveyEquipmentEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.equipment, in: context)!, insertInto: context)
            CaveMap.apply(item, to: entity)
            try context.save()
        }
    }

    public func delete(id: UUID) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyEquipmentEntity>(entityName: CaveEntityName.equipment)
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            try context.fetch(request).forEach(context.delete)
            try context.save()
        }
    }
}

public final class CoreDataCavePreferencesRepository: CavePreferencesRepository, @unchecked Sendable {
    private let store: CaveDataStore
    private let singletonID = UUID(uuidString: "B2222222-C333-D444-E555-F66666666666")!

    public init(store: CaveDataStore) { self.store = store }

    public func load() async throws -> SurveyPreferences {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyPreferencesEntity>(entityName: CaveEntityName.preferences)
            if let entity = try context.fetch(request).first {
                return CaveMap.preferences(entity)
            }
            let entity = SurveyPreferencesEntity(
                entity: NSEntityDescription.entity(forEntityName: CaveEntityName.preferences, in: context)!,
                insertInto: context
            )
            entity.id = self.singletonID
            let defaults = SurveyPreferences()
            CaveMap.apply(defaults, to: entity)
            try context.save()
            return defaults
        }
    }

    public func save(_ preferences: SurveyPreferences) async throws {
        try await store.perform { context in
            let request = NSFetchRequest<SurveyPreferencesEntity>(entityName: CaveEntityName.preferences)
            let entity = try context.fetch(request).first
                ?? SurveyPreferencesEntity(entity: NSEntityDescription.entity(forEntityName: CaveEntityName.preferences, in: context)!, insertInto: context)
            entity.id = self.singletonID
            CaveMap.apply(preferences, to: entity)
            try context.save()
        }
    }
}
