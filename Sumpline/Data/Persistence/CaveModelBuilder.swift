import CoreData
import Foundation

enum CaveEntityName {
    static let cave = "CaveRecordEntity"
    static let trip = "SurveyTripEntity"
    static let station = "SurveyStationEntity"
    static let leg = "SurveyLegEntity"
    static let splay = "SurveySplayEntity"
    static let instrument = "SurveyInstrumentEntity"
    static let pitch = "SurveyPitchEntity"
    static let equipment = "SurveyEquipmentEntity"
    static let preferences = "SurveyPreferencesEntity"
}

enum CaveModelBuilder {
    static func makeModel() -> NSManagedObjectModel {
        let cave = entity(CaveEntityName.cave, className: NSStringFromClass(CaveRecordEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("name", .stringAttributeType),
            attr("region", .stringAttributeType),
            attr("notes", .stringAttributeType)
        ])
        let trip = entity(CaveEntityName.trip, className: NSStringFromClass(SurveyTripEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("caveId", .UUIDAttributeType),
            attr("title", .stringAttributeType),
            attr("startedAt", .dateAttributeType),
            attr("durationHours", .doubleAttributeType),
            attr("surveyorNamesCSV", .stringAttributeType),
            attr("grade", .stringAttributeType)
        ])
        let station = entity(CaveEntityName.station, className: NSStringFromClass(SurveyStationEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("caveId", .UUIDAttributeType),
            attr("name", .stringAttributeType),
            attr("comment", .stringAttributeType)
        ])
        let leg = entity(CaveEntityName.leg, className: NSStringFromClass(SurveyLegEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("tripId", .UUIDAttributeType),
            attr("fromStation", .stringAttributeType),
            attr("toStation", .stringAttributeType),
            attr("tapeMetres", .doubleAttributeType),
            attr("compassDegrees", .doubleAttributeType),
            attr("clinoDegrees", .doubleAttributeType),
            attr("backsightCompass", .doubleAttributeType, optional: true),
            attr("backsightClino", .doubleAttributeType, optional: true),
            attr("left", .doubleAttributeType),
            attr("right", .doubleAttributeType),
            attr("up", .doubleAttributeType),
            attr("down", .doubleAttributeType)
        ])
        let splay = entity(CaveEntityName.splay, className: NSStringFromClass(SurveySplayEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("tripId", .UUIDAttributeType),
            attr("fromStation", .stringAttributeType),
            attr("tapeMetres", .doubleAttributeType),
            attr("compassDegrees", .doubleAttributeType),
            attr("clinoDegrees", .doubleAttributeType)
        ])
        let instrument = entity(CaveEntityName.instrument, className: NSStringFromClass(SurveyInstrumentEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("name", .stringAttributeType),
            attr("declinationDegrees", .doubleAttributeType),
            attr("tapeCalibration", .doubleAttributeType),
            attr("compassPrecision", .doubleAttributeType),
            attr("clinoPrecision", .doubleAttributeType)
        ])
        let pitch = entity(CaveEntityName.pitch, className: NSStringFromClass(SurveyPitchEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("caveId", .UUIDAttributeType),
            attr("name", .stringAttributeType),
            attr("depthMetres", .doubleAttributeType),
            attr("ropeMetres", .doubleAttributeType),
            attr("anchors", .integer16AttributeType),
            attr("rebelays", .integer16AttributeType),
            attr("deviations", .integer16AttributeType, defaultValue: 0),
            attr("notes", .stringAttributeType)
        ])
        let equipment = entity(CaveEntityName.equipment, className: NSStringFromClass(SurveyEquipmentEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("name", .stringAttributeType),
            attr("category", .stringAttributeType),
            attr("isPacked", .booleanAttributeType)
        ])
        let preferences = entity(CaveEntityName.preferences, className: NSStringFromClass(SurveyPreferencesEntity.self), attributes: [
            attr("id", .UUIDAttributeType),
            attr("declinationDegrees", .doubleAttributeType),
            attr("lengthUnit", .stringAttributeType),
            attr("showBacksights", .booleanAttributeType)
        ])

        for item in [cave, trip, station, leg, splay, instrument, pitch, equipment, preferences] {
            item.uniquenessConstraints = [["id"]]
        }

        let model = NSManagedObjectModel()
        model.entities = [cave, trip, station, leg, splay, instrument, pitch, equipment, preferences]
        return model
    }

    private static func entity(_ name: String, className: String, attributes: [NSAttributeDescription]) -> NSEntityDescription {
        let entity = NSEntityDescription()
        entity.name = name
        entity.managedObjectClassName = className
        entity.properties = attributes
        return entity
    }

    private static func attr(
        _ name: String,
        _ type: NSAttributeType,
        optional: Bool = false,
        defaultValue: Any? = nil
    ) -> NSAttributeDescription {
        let description = NSAttributeDescription()
        description.name = name
        description.attributeType = type
        description.isOptional = optional
        description.defaultValue = defaultValue
        return description
    }
}
