import CoreData
import Foundation

@objc(CaveRecordEntity)
public final class CaveRecordEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var name: String
    @NSManaged public var region: String
    @NSManaged public var notes: String
}

@objc(SurveyTripEntity)
public final class SurveyTripEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var caveId: UUID
    @NSManaged public var title: String
    @NSManaged public var startedAt: Date
    @NSManaged public var durationHours: Double
    @NSManaged public var surveyorNamesCSV: String
    @NSManaged public var grade: String
}

@objc(SurveyStationEntity)
public final class SurveyStationEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var caveId: UUID
    @NSManaged public var name: String
    @NSManaged public var comment: String
}

@objc(SurveyLegEntity)
public final class SurveyLegEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var tripId: UUID
    @NSManaged public var fromStation: String
    @NSManaged public var toStation: String
    @NSManaged public var tapeMetres: Double
    @NSManaged public var compassDegrees: Double
    @NSManaged public var clinoDegrees: Double
    @NSManaged public var backsightCompass: NSNumber?
    @NSManaged public var backsightClino: NSNumber?
    @NSManaged public var left: Double
    @NSManaged public var right: Double
    @NSManaged public var up: Double
    @NSManaged public var down: Double
}

@objc(SurveySplayEntity)
public final class SurveySplayEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var tripId: UUID
    @NSManaged public var fromStation: String
    @NSManaged public var tapeMetres: Double
    @NSManaged public var compassDegrees: Double
    @NSManaged public var clinoDegrees: Double
}

@objc(SurveyInstrumentEntity)
public final class SurveyInstrumentEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var name: String
    @NSManaged public var declinationDegrees: Double
    @NSManaged public var tapeCalibration: Double
    @NSManaged public var compassPrecision: Double
    @NSManaged public var clinoPrecision: Double
}

@objc(SurveyPitchEntity)
public final class SurveyPitchEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var caveId: UUID
    @NSManaged public var name: String
    @NSManaged public var depthMetres: Double
    @NSManaged public var ropeMetres: Double
    @NSManaged public var anchors: Int16
    @NSManaged public var rebelays: Int16
    @NSManaged public var deviations: Int16
    @NSManaged public var notes: String
}

@objc(SurveyEquipmentEntity)
public final class SurveyEquipmentEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var name: String
    @NSManaged public var category: String
    @NSManaged public var isPacked: Bool
}

@objc(SurveyPreferencesEntity)
public final class SurveyPreferencesEntity: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var declinationDegrees: Double
    @NSManaged public var lengthUnit: String
    @NSManaged public var showBacksights: Bool
}
