import CoreGraphics
import XCTest
@testable import Sumpline

final class SurveyDigestTests: XCTestCase {
    private func digest() -> SurveyDigest {
        let cave = CaveRecord(name: "Marble Sink", region: "Yorkshire Dales")
        let trip = SurveyTrip(
            caveId: cave.id,
            title: "Entrance series",
            startedAt: Date(timeIntervalSince1970: 1_700_000_000),
            durationHours: 5,
            surveyorNames: ["Nia"],
            grade: "5b"
        )
        let legs = [
            SurveyLeg(tripId: trip.id, fromStation: "A1", toStation: "A2", tapeMetres: 20, compassDegrees: 90, clinoDegrees: -30),
            SurveyLeg(tripId: trip.id, fromStation: "A2", toStation: "A3", tapeMetres: 20, compassDegrees: 90, clinoDegrees: -30),
            SurveyLeg(tripId: trip.id, fromStation: "A2", toStation: "S1", tapeMetres: 10, compassDegrees: 0, clinoDegrees: -10)
        ]
        return BuildSurveyDigestUseCase.assemble(cave: cave, trips: [trip], legs: legs, declinationDegrees: 0)
    }

    func test_givenLegs_whenAssembled_thenMainLineDescendsFromTheEntrance() {
        // Given / When
        let digest = digest()
        // Then
        XCTAssertEqual(digest.mainLine.map(\.station), ["A1", "A2", "A3"])
        XCTAssertEqual(digest.mainLine.first?.depthMetres ?? -1, 0, accuracy: 0.001)
    }

    func test_givenLegs_whenAssembled_thenSidePassageBecomesABranch() {
        let digest = digest()
        XCTAssertEqual(digest.branches.count, 1)
        XCTAssertEqual(digest.branches.first?.parent, "A2")
    }

    func test_givenLegs_whenDeepest_thenTwiceTheSingleLegDrop() {
        let digest = digest()
        XCTAssertEqual(digest.deepestMetres, 20, accuracy: 0.001)
    }

    func test_givenLegs_whenTotalLength_thenSumsTape() {
        XCTAssertEqual(digest().totalLengthMetres, 50, accuracy: 0.001)
    }

    func test_givenSurvey_whenBanner_thenReadsLegsAndDepth() {
        // Given / When
        let banner = digest().banner
        // Then
        XCTAssertEqual(banner, "3 legs \u{00B7} \u{2212}20.0 m")
    }

    func test_givenNoLegs_whenBanner_thenSaysSoPlainly() {
        let empty = BuildSurveyDigestUseCase.assemble(cave: nil, trips: [], legs: [], declinationDegrees: 0)
        XCTAssertEqual(empty.banner, "No legs surveyed")
        XCTAssertTrue(empty.mainLine.isEmpty)
    }

    func test_givenBranchStation_whenDepthLookedUp_thenFoundOffTheMainLine() {
        let digest = digest()
        XCTAssertEqual(digest.depthMetres(of: "S1"), 11.736, accuracy: 0.01)
    }

    func test_givenUnknownStation_whenDepthLookedUp_thenZero() {
        XCTAssertEqual(digest().depthMetres(of: "Z9"), 0, accuracy: 0.001)
    }

    func test_givenTrip_whenReducedLegsFetched_thenKeepsBookOrder() {
        let digest = digest()
        guard let trip = digest.trips.first else { return XCTFail("Seeded digest lost its trip") }
        let reduced = digest.reducedLegs(inTrip: trip.id)
        XCTAssertEqual(reduced.count, 3)
        XCTAssertEqual(reduced.first?.fromStation, "A1")
    }

    func test_givenTerminus_whenRead_thenLastMainLineStation() {
        XCTAssertEqual(digest().terminus?.station, "A3")
    }

    func test_givenDeclination_whenAssembled_thenBearingsRotate() {
        // Given the same legs reduced with a 90 degree declination
        let cave = CaveRecord(name: "Marble Sink", region: "Dales")
        let trip = SurveyTrip(caveId: cave.id, title: "t", startedAt: .now, durationHours: 1, surveyorNames: [], grade: "5a")
        let legs = [SurveyLeg(tripId: trip.id, fromStation: "A1", toStation: "A2", tapeMetres: 10, compassDegrees: 0, clinoDegrees: 0)]
        // When
        let plain = BuildSurveyDigestUseCase.assemble(cave: cave, trips: [trip], legs: legs, declinationDegrees: 0)
        let shifted = BuildSurveyDigestUseCase.assemble(cave: cave, trips: [trip], legs: legs, declinationDegrees: 90)
        // Then
        XCTAssertEqual(plain.coordinates["A2"]?.y ?? 0, 10, accuracy: 0.001)
        XCTAssertEqual(shifted.coordinates["A2"]?.x ?? 0, 10, accuracy: 0.001)
    }
}

final class StationNamingTests: XCTestCase {
    func test_givenTakenNames_whenNext_thenSkipsPastThem() {
        XCTAssertEqual(StationNaming.next(after: "A1", taken: ["A1", "A2"]), "A3")
    }

    func test_givenSeriesRollover_whenNext_thenCarriesTheNumber() {
        XCTAssertEqual(StationNaming.next(after: "S9", taken: []), "S10")
    }

    func test_givenNoTrailingNumber_whenNext_thenStartsAtOne() {
        XCTAssertEqual(StationNaming.next(after: "X", taken: []), "X1")
    }

    func test_givenBareNumber_whenNext_thenFallsBackToSeriesA() {
        XCTAssertEqual(StationNaming.next(after: "7", taken: []), "A8")
    }
}

final class PassageOutlineTests: XCTestCase {
    func test_givenLrud_whenCorners_thenBoxesTheStation() {
        // Given / When
        let corners = PassageOutline.corners(left: 1, right: 2, up: 3, down: 4)
        // Then
        XCTAssertEqual(corners.count, 4)
        XCTAssertEqual(Double(corners[0].x), -1, accuracy: 0.001)
        XCTAssertEqual(Double(corners[0].y), 3, accuracy: 0.001)
        XCTAssertEqual(Double(corners[2].x), 2, accuracy: 0.001)
        XCTAssertEqual(Double(corners[2].y), -4, accuracy: 0.001)
    }

    func test_givenNegativeReadings_whenCorners_thenClampedToZero() {
        let corners = PassageOutline.corners(left: -5, right: 1, up: 1, down: 1)
        XCTAssertEqual(Double(corners[0].x), 0, accuracy: 0.001)
    }

    func test_givenLrud_whenArea_thenWidthTimesHeight() {
        XCTAssertEqual(PassageOutline.areaSquareMetres(left: 1, right: 2, up: 3, down: 4), 21, accuracy: 0.001)
    }

    func test_givenPassages_whenFitScale_thenWidestFillsTheSide() {
        let scale = PassageOutline.fitScale(legs: [(left: 1, right: 1, up: 1, down: 1)], side: 100)
        XCTAssertEqual(Double(scale), 50, accuracy: 0.001)
    }

    func test_givenNoPassages_whenFitScale_thenSideStandsIn() {
        XCTAssertEqual(Double(PassageOutline.fitScale(legs: [], side: 100)), 100, accuracy: 0.001)
    }
}
