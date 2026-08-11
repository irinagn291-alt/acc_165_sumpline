import Foundation

public struct CaveRecord: Identifiable, Equatable, Sendable, Hashable {
    public var id: UUID
    public var name: String
    public var region: String
    public var notes: String

    public init(id: UUID = UUID(), name: String, region: String, notes: String = "") {
        self.id = id
        self.name = name
        self.region = region
        self.notes = notes
    }
}

public struct SurveyTrip: Identifiable, Equatable, Sendable, Hashable {
    public var id: UUID
    public var caveId: UUID
    public var title: String
    public var startedAt: Date
    public var durationHours: Double
    public var surveyorNames: [String]
    public var grade: String

    public init(
        id: UUID = UUID(),
        caveId: UUID,
        title: String,
        startedAt: Date,
        durationHours: Double,
        surveyorNames: [String],
        grade: String
    ) {
        self.id = id
        self.caveId = caveId
        self.title = title
        self.startedAt = startedAt
        self.durationHours = durationHours
        self.surveyorNames = surveyorNames
        self.grade = grade
    }
}

public struct SurveyStation: Identifiable, Equatable, Sendable, Hashable {
    public var id: UUID
    public var caveId: UUID
    public var name: String
    public var comment: String

    public init(id: UUID = UUID(), caveId: UUID, name: String, comment: String = "") {
        self.id = id
        self.caveId = caveId
        self.name = name
        self.comment = comment
    }
}

public struct SurveyLeg: Identifiable, Equatable, Sendable, Hashable {
    public var id: UUID
    public var tripId: UUID
    public var fromStation: String
    public var toStation: String
    public var tapeMetres: Double
    public var compassDegrees: Double
    public var clinoDegrees: Double
    public var backsightCompass: Double?
    public var backsightClino: Double?
    public var left: Double
    public var right: Double
    public var up: Double
    public var down: Double

    public init(
        id: UUID = UUID(),
        tripId: UUID,
        fromStation: String,
        toStation: String,
        tapeMetres: Double,
        compassDegrees: Double,
        clinoDegrees: Double,
        backsightCompass: Double? = nil,
        backsightClino: Double? = nil,
        left: Double = 1,
        right: Double = 1,
        up: Double = 1,
        down: Double = 1
    ) {
        self.id = id
        self.tripId = tripId
        self.fromStation = fromStation
        self.toStation = toStation
        self.tapeMetres = tapeMetres
        self.compassDegrees = compassDegrees
        self.clinoDegrees = clinoDegrees
        self.backsightCompass = backsightCompass
        self.backsightClino = backsightClino
        self.left = left
        self.right = right
        self.up = up
        self.down = down
    }
}

public struct SurveySplay: Identifiable, Equatable, Sendable, Hashable {
    public var id: UUID
    public var tripId: UUID
    public var fromStation: String
    public var tapeMetres: Double
    public var compassDegrees: Double
    public var clinoDegrees: Double

    public init(
        id: UUID = UUID(),
        tripId: UUID,
        fromStation: String,
        tapeMetres: Double,
        compassDegrees: Double,
        clinoDegrees: Double
    ) {
        self.id = id
        self.tripId = tripId
        self.fromStation = fromStation
        self.tapeMetres = tapeMetres
        self.compassDegrees = compassDegrees
        self.clinoDegrees = clinoDegrees
    }
}

public struct SurveyInstrumentSet: Identifiable, Equatable, Sendable, Hashable {
    public var id: UUID
    public var name: String
    public var declinationDegrees: Double
    public var tapeCalibration: Double
    public var compassPrecision: Double
    public var clinoPrecision: Double

    public init(
        id: UUID = UUID(),
        name: String,
        declinationDegrees: Double,
        tapeCalibration: Double = 1,
        compassPrecision: Double = 1,
        clinoPrecision: Double = 1
    ) {
        self.id = id
        self.name = name
        self.declinationDegrees = declinationDegrees
        self.tapeCalibration = tapeCalibration
        self.compassPrecision = compassPrecision
        self.clinoPrecision = clinoPrecision
    }
}

public struct SurveyPitch: Identifiable, Equatable, Sendable, Hashable {
    public var id: UUID
    public var caveId: UUID
    public var name: String
    public var depthMetres: Double
    public var ropeMetres: Double
    public var anchors: Int
    public var rebelays: Int
    public var deviations: Int
    public var notes: String

    public init(
        id: UUID = UUID(),
        caveId: UUID,
        name: String,
        depthMetres: Double,
        ropeMetres: Double,
        anchors: Int,
        rebelays: Int,
        deviations: Int = 0,
        notes: String = ""
    ) {
        self.id = id
        self.caveId = caveId
        self.name = name
        self.depthMetres = depthMetres
        self.ropeMetres = ropeMetres
        self.anchors = anchors
        self.rebelays = rebelays
        self.deviations = deviations
        self.notes = notes
    }
}

public struct SurveyEquipmentItem: Identifiable, Equatable, Sendable, Hashable {
    public var id: UUID
    public var name: String
    public var category: String
    public var isPacked: Bool

    public init(id: UUID = UUID(), name: String, category: String, isPacked: Bool = false) {
        self.id = id
        self.name = name
        self.category = category
        self.isPacked = isPacked
    }
}

public struct SurveyPreferences: Equatable, Sendable {
    public var declinationDegrees: Double
    public var lengthUnit: String
    public var showBacksights: Bool

    public init(declinationDegrees: Double = 0, lengthUnit: String = "m", showBacksights: Bool = true) {
        self.declinationDegrees = declinationDegrees
        self.lengthUnit = lengthUnit
        self.showBacksights = showBacksights
    }
}

public struct CartesianPoint: Equatable, Sendable, Hashable {
    public var x: Double
    public var y: Double
    public var z: Double

    public init(x: Double, y: Double, z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }
}

public struct ReducedLeg: Equatable, Sendable, Hashable {
    public var fromStation: String
    public var toStation: String
    public var dx: Double
    public var dy: Double
    public var dz: Double
    public var length: Double

    public init(fromStation: String, toStation: String, dx: Double, dy: Double, dz: Double, length: Double) {
        self.fromStation = fromStation
        self.toStation = toStation
        self.dx = dx
        self.dy = dy
        self.dz = dz
        self.length = length
    }
}

public struct LoopClosureResult: Equatable, Sendable {
    public var loopStations: [String]
    public var misclosureX: Double
    public var misclosureY: Double
    public var misclosureZ: Double
    public var misclosureLength: Double
    public var totalLoopLength: Double
    public var correctedLegs: [ReducedLeg]
    public var relativeError: Double

    public init(
        loopStations: [String],
        misclosureX: Double,
        misclosureY: Double,
        misclosureZ: Double,
        misclosureLength: Double,
        totalLoopLength: Double,
        correctedLegs: [ReducedLeg],
        relativeError: Double
    ) {
        self.loopStations = loopStations
        self.misclosureX = misclosureX
        self.misclosureY = misclosureY
        self.misclosureZ = misclosureZ
        self.misclosureLength = misclosureLength
        self.totalLoopLength = totalLoopLength
        self.correctedLegs = correctedLegs
        self.relativeError = relativeError
    }
}

public struct SurveyStatsSnapshot: Equatable, Sendable {
    public var lengthPerTrip: [String: Double]
    public var lengthPerYear: [Int: Double]
    public var meanClosureError: Double
    public var gradeDistribution: [String: Int]
    public var depthRecord: Double
    public var surveyRateMetresPerHour: Double
    public var passageBearings: [Double]
    public var closureErrors: [Double]

    public init(
        lengthPerTrip: [String: Double],
        lengthPerYear: [Int: Double],
        meanClosureError: Double,
        gradeDistribution: [String: Int],
        depthRecord: Double,
        surveyRateMetresPerHour: Double,
        passageBearings: [Double],
        closureErrors: [Double]
    ) {
        self.lengthPerTrip = lengthPerTrip
        self.lengthPerYear = lengthPerYear
        self.meanClosureError = meanClosureError
        self.gradeDistribution = gradeDistribution
        self.depthRecord = depthRecord
        self.surveyRateMetresPerHour = surveyRateMetresPerHour
        self.passageBearings = passageBearings
        self.closureErrors = closureErrors
    }
}

public struct CaveReferenceEntry: Identifiable, Equatable, Sendable, Hashable {
    public var id: String
    public var title: String
    public var category: String
    public var body: String

    public init(id: String, title: String, category: String, body: String) {
        self.id = id
        self.title = title
        self.category = category
        self.body = body
    }
}

public enum CaveError: Error, Equatable, LocalizedError {
    case storeFailure(String)
    case notFound
    case invalidSurvey(String)

    public var errorDescription: String? {
        switch self {
        case .storeFailure(let message): return message
        case .notFound: return "Record not found."
        case .invalidSurvey(let message): return message
        }
    }
}
