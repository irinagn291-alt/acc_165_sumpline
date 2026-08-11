import Foundation

public struct CaveSeeder: Sendable {
    private let caves: CaveRepository
    private let trips: TripRepository
    private let stations: StationRepository
    private let legs: LegRepository
    private let splays: SplayRepository
    private let instruments: InstrumentRepository
    private let pitches: PitchRepository
    private let equipment: EquipmentRepository

    public init(
        caves: CaveRepository,
        trips: TripRepository,
        stations: StationRepository,
        legs: LegRepository,
        splays: SplayRepository,
        instruments: InstrumentRepository,
        pitches: PitchRepository,
        equipment: EquipmentRepository
    ) {
        self.caves = caves
        self.trips = trips
        self.stations = stations
        self.legs = legs
        self.splays = splays
        self.instruments = instruments
        self.pitches = pitches
        self.equipment = equipment
    }

    /// One shift of the surveyed system: a titled trip and the legs booked on it.
    struct Shift {
        let title: String
        let monthsAgo: Int
        let hours: Double
        let grade: String
        let surveyors: [String]
        let legs: [(from: String, to: String, tape: Double, compass: Double, clino: Double, lrud: (Double, Double, Double, Double))]
    }

    public func seedIfEmpty() async throws {
        guard try await caves.fetchAll().isEmpty else { return }

        let marble = CaveRecord(
            id: UUID(uuidString: "5A4B21D7-6C08-4F19-9B32-0E7C41A93601")!,
            name: "Marble Sink",
            region: "Yorkshire Dales",
            notes: "Streamway to the deep sump, with a bypass loop that never quite closes."
        )
        let echo = CaveRecord(
            id: UUID(uuidString: "5A4B21D7-6C08-4F19-9B32-0E7C41A93602")!,
            name: "Echo Rift",
            region: "Derbyshire",
            notes: "Short rift descent surveyed in one push."
        )
        try await caves.save(marble)
        try await caves.save(echo)

        try await instruments.save(
            SurveyInstrumentSet(
                name: "Suunto KB-14 / PM-5",
                declinationDegrees: -1.2,
                tapeCalibration: 1,
                compassPrecision: 1,
                clinoPrecision: 1
            )
        )

        try await book(shifts: Self.marbleShifts, in: marble)
        try await book(shifts: Self.echoShifts, in: echo)

        let stationComments: [(String, String)] = [
            ("A1", "Entrance shakehole, tagged"),
            ("A2", "Head of the entrance pitch"),
            ("A3", "Foot of the pitch, streamway starts"),
            ("A4", "Bypass junction"),
            ("A5", "Cascade top"),
            ("A6", "Bypass rejoins"),
            ("A7", "Aven chamber"),
            ("A8", "Wet crawl"),
            ("A9", "Sump pool, current terminus"),
            ("B1", "Bypass, dry oxbow"),
            ("B2", "Bypass, tight rift"),
            ("S1", "Left inlet, first bend"),
            ("S2", "Left inlet, choked"),
            ("T1", "Aven inlet"),
            ("T2", "Aven, climbable")
        ]
        for (name, comment) in stationComments {
            try await stations.save(SurveyStation(caveId: marble.id, name: name, comment: comment))
        }

        try await splays.save(SurveySplay(tripId: try await firstTripID(for: marble), fromStation: "A5", tapeMetres: 3.5, compassDegrees: 45, clinoDegrees: 0))

        try await pitches.save(
            SurveyPitch(
                caveId: marble.id,
                name: "Entrance Pitch",
                depthMetres: 26,
                ropeMetres: 40,
                anchors: 2,
                rebelays: 2,
                deviations: 1,
                notes: "Y-hang off the tag bolts, rebelay clear of the water."
            )
        )
        try await pitches.save(
            SurveyPitch(
                caveId: marble.id,
                name: "Marble Cascade",
                depthMetres: 17,
                ropeMetres: 20,
                anchors: 1,
                rebelays: 1,
                deviations: 1,
                notes: "Deviation pulls the rope out of the spray."
            )
        )
        try await pitches.save(
            SurveyPitch(
                caveId: echo.id,
                name: "Echo Drop",
                depthMetres: 38,
                ropeMetres: 45,
                anchors: 3,
                rebelays: 3,
                deviations: 2,
                notes: "Free-hanging below the second rebelay."
            )
        )

        let kit: [(String, String)] = [
            ("Tape 30 m", "Survey"),
            ("Suunto KB-14", "Survey"),
            ("Suunto PM-5", "Survey"),
            ("Survey book", "Survey"),
            ("Peli case", "Survey"),
            ("10 mm rope 40 m", "Rigging"),
            ("Maillons", "Rigging"),
            ("Deviation slings", "Rigging"),
            ("Cowstails", "Personal"),
            ("Helmet light", "Personal"),
            ("Spare cells", "Personal"),
            ("Warm layer", "Personal")
        ]
        for (index, item) in kit.enumerated() {
            try await equipment.save(
                SurveyEquipmentItem(name: item.0, category: item.1, isPacked: index % 3 != 2)
            )
        }
    }

    private func book(shifts: [Shift], in cave: CaveRecord) async throws {
        let calendar = Calendar.current
        let now = Date()
        for shift in shifts {
            let started = calendar.date(byAdding: .month, value: -shift.monthsAgo, to: now) ?? now
            let trip = SurveyTrip(
                caveId: cave.id,
                title: shift.title,
                startedAt: started,
                durationHours: shift.hours,
                surveyorNames: shift.surveyors,
                grade: shift.grade
            )
            try await trips.save(trip)
            for entry in shift.legs {
                try await legs.save(
                    SurveyLeg(
                        tripId: trip.id,
                        fromStation: entry.from,
                        toStation: entry.to,
                        tapeMetres: entry.tape,
                        compassDegrees: entry.compass,
                        clinoDegrees: entry.clino,
                        backsightCompass: (entry.compass + 180).truncatingRemainder(dividingBy: 360),
                        backsightClino: -entry.clino,
                        left: entry.lrud.0,
                        right: entry.lrud.1,
                        up: entry.lrud.2,
                        down: entry.lrud.3
                    )
                )
            }
        }
    }

    private func firstTripID(for cave: CaveRecord) async throws -> UUID {
        let all = try await trips.fetchAll().filter { $0.caveId == cave.id }
        guard let first = all.sorted(by: { $0.startedAt < $1.startedAt }).first else {
            throw CaveError.invalidSurvey("Seed produced no trips.")
        }
        return first.id
    }

    /// Marble Sink descends about 90 m over 15 legs, with two inlets and one bypass loop.
    static let marbleShifts: [Shift] = [
        Shift(
            title: "Entrance series",
            monthsAgo: 14,
            hours: 5,
            grade: "5b",
            surveyors: ["Nia", "Owen"],
            legs: [
                ("A1", "A2", 22, 118, -38, (1.2, 0.8, 2.4, 0.4)),
                ("A2", "A3", 18, 96, -72, (0.9, 1.1, 6.0, 0.5)),
                ("A3", "A4", 26, 130, -22, (1.6, 1.4, 2.0, 0.6))
            ]
        ),
        Shift(
            title: "Bypass loop",
            monthsAgo: 11,
            hours: 6,
            grade: "5c",
            surveyors: ["Nia", "Pia", "Owen"],
            legs: [
                ("A4", "A5", 15, 108, -65, (0.8, 0.9, 4.0, 0.3)),
                ("A5", "A6", 30, 142, -12, (2.2, 1.8, 1.6, 0.8)),
                ("A4", "B1", 20, 75, -15, (0.6, 0.7, 1.4, 0.3)),
                ("B1", "B2", 22, 168, -30, (0.5, 0.5, 1.2, 0.2)),
                ("B2", "A6", 12.6, 175, -18, (0.7, 0.9, 1.5, 0.4))
            ]
        ),
        Shift(
            title: "Marble Cascade",
            monthsAgo: 8,
            hours: 4.5,
            grade: "5b",
            surveyors: ["Owen", "Pia"],
            legs: [
                ("A6", "A7", 20, 120, -55, (1.1, 1.3, 5.0, 0.5)),
                ("A7", "A8", 24, 150, -8, (1.9, 2.1, 1.4, 0.7))
            ]
        ),
        Shift(
            title: "Sump approach",
            monthsAgo: 5,
            hours: 4,
            grade: "5a",
            surveyors: ["Nia", "Owen"],
            legs: [
                ("A8", "A9", 16, 128, -40, (0.9, 1.0, 1.2, 1.8))
            ]
        ),
        Shift(
            title: "Left inlet",
            monthsAgo: 3,
            hours: 3.5,
            grade: "4b",
            surveyors: ["Pia"],
            legs: [
                ("A5", "S1", 12, 210, -5, (0.5, 0.6, 1.0, 0.3)),
                ("S1", "S2", 14, 195, -18, (0.4, 0.4, 0.8, 0.2))
            ]
        ),
        Shift(
            title: "Aven series",
            monthsAgo: 1,
            hours: 5.5,
            grade: "5b",
            surveyors: ["Nia", "Pia"],
            legs: [
                ("A7", "T1", 18, 65, -10, (0.8, 0.8, 7.0, 0.4)),
                ("T1", "T2", 11, 40, -25, (0.6, 0.7, 3.0, 0.3))
            ]
        )
    ]

    static let echoShifts: [Shift] = [
        Shift(
            title: "Rift descent",
            monthsAgo: 7,
            hours: 4,
            grade: "5a",
            surveyors: ["Owen"],
            legs: [
                ("E1", "E2", 12, 205, -72, (0.6, 0.6, 8.0, 0.3)),
                ("E2", "E3", 18, 198, -48, (0.7, 0.8, 4.0, 0.4)),
                ("E3", "E4", 22, 186, -28, (0.9, 1.0, 3.0, 0.5)),
                ("E4", "E5", 16, 174, -35, (0.7, 0.8, 2.5, 0.4)),
                ("E5", "E6", 14, 160, -52, (0.5, 0.6, 3.5, 0.3)),
                ("E6", "E7", 11, 148, -40, (0.5, 0.5, 2.0, 0.3))
            ]
        ),
        Shift(
            title: "Side chamber",
            monthsAgo: 6,
            hours: 2.5,
            grade: "4c",
            surveyors: ["Owen", "Pia"],
            legs: [
                ("E3", "F1", 9, 95, -8, (1.2, 1.0, 2.0, 0.5)),
                ("F1", "F2", 13, 110, -18, (0.8, 0.9, 1.5, 0.4))
            ]
        )
    ]
}
