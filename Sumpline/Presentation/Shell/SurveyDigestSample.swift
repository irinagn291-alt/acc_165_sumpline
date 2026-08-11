#if DEBUG
import Foundation

extension SurveyDigest {
    /// A short descending traverse with one side passage, for previews only.
    static var preview: SurveyDigest {
        let cave = CaveRecord(name: "Marble Sink", region: "Yorkshire Dales")
        let trip = SurveyTrip(
            caveId: cave.id,
            title: "Entrance series",
            startedAt: Date(timeIntervalSince1970: 1_700_000_000),
            durationHours: 5,
            surveyorNames: ["Nia", "Owen"],
            grade: "5b"
        )
        let legs = [
            SurveyLeg(tripId: trip.id, fromStation: "A1", toStation: "A2", tapeMetres: 22, compassDegrees: 118, clinoDegrees: -38),
            SurveyLeg(tripId: trip.id, fromStation: "A2", toStation: "A3", tapeMetres: 18, compassDegrees: 96, clinoDegrees: -72),
            SurveyLeg(tripId: trip.id, fromStation: "A3", toStation: "A4", tapeMetres: 26, compassDegrees: 130, clinoDegrees: -22),
            SurveyLeg(tripId: trip.id, fromStation: "A3", toStation: "S1", tapeMetres: 12, compassDegrees: 210, clinoDegrees: -6)
        ]
        return BuildSurveyDigestUseCase.assemble(cave: cave, trips: [trip], legs: legs, declinationDegrees: 0)
    }
}
#endif
