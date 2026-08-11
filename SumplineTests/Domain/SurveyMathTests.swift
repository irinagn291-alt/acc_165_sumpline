import XCTest
@testable import Sumpline

final class SurveyMathTests: XCTestCase {
    func test_givenHorizontalNorthLeg_whenReduce_thenDYEqualsTape() {
        // Given / When
        let r = SurveyMath.reduceLeg(tapeMetres: 10, compassDegrees: 0, clinoDegrees: 0)
        // Then
        XCTAssertEqual(r.dy, 10, accuracy: 0.001)
        XCTAssertEqual(r.dx, 0, accuracy: 0.001)
        XCTAssertEqual(r.dz, 0, accuracy: 0.001)
    }

    func test_givenEastLeg_whenReduce_thenDXEqualsTape() {
        let r = SurveyMath.reduceLeg(tapeMetres: 5, compassDegrees: 90, clinoDegrees: 0)
        XCTAssertEqual(r.dx, 5, accuracy: 0.001)
        XCTAssertEqual(r.dy, 0, accuracy: 0.001)
    }

    func test_givenDownPitch_whenReduce_thenNegativeDZ() {
        let r = SurveyMath.reduceLeg(tapeMetres: 10, compassDegrees: 0, clinoDegrees: -90)
        XCTAssertEqual(r.dz, -10, accuracy: 0.001)
    }

    func test_givenDeclination_whenReduce_thenBearingShifts() {
        let plain = SurveyMath.reduceLeg(tapeMetres: 10, compassDegrees: 0, clinoDegrees: 0, declinationDegrees: 0)
        let shifted = SurveyMath.reduceLeg(tapeMetres: 10, compassDegrees: 0, clinoDegrees: 0, declinationDegrees: 90)
        XCTAssertEqual(shifted.dx, plain.dy, accuracy: 0.001)
    }

    func test_givenClosedSquare_whenFindLoops_thenDetectsCycle() {
        // Given
        let legs = [
            ReducedLeg(fromStation: "A", toStation: "B", dx: 10, dy: 0, dz: 0, length: 10),
            ReducedLeg(fromStation: "B", toStation: "C", dx: 0, dy: 10, dz: 0, length: 10),
            ReducedLeg(fromStation: "C", toStation: "D", dx: -10, dy: 0, dz: 0, length: 10),
            ReducedLeg(fromStation: "D", toStation: "A", dx: 0, dy: -10, dz: 0, length: 10)
        ]
        // When
        let loops = SurveyMath.findLoops(legs: legs)
        // Then
        XCTAssertFalse(loops.isEmpty)
        XCTAssertEqual(loops.first?.count, 4)
    }

    func test_givenPerfectLoop_whenClose_thenZeroMisclosure() throws {
        let legs = [
            ReducedLeg(fromStation: "A", toStation: "B", dx: 10, dy: 0, dz: 0, length: 10),
            ReducedLeg(fromStation: "B", toStation: "C", dx: 0, dy: 10, dz: 0, length: 10),
            ReducedLeg(fromStation: "C", toStation: "D", dx: -10, dy: 0, dz: 0, length: 10),
            ReducedLeg(fromStation: "D", toStation: "A", dx: 0, dy: -10, dz: 0, length: 10)
        ]
        let result = try SurveyMath.closeLoop(legs: legs, loopStations: ["A", "B", "C", "D"])
        XCTAssertEqual(result.misclosureLength, 0, accuracy: 0.0001)
    }

    func test_givenMisclosedLoop_whenClose_thenDistributesByLength() throws {
        let legs = [
            ReducedLeg(fromStation: "A", toStation: "B", dx: 10, dy: 0, dz: 0, length: 10),
            ReducedLeg(fromStation: "B", toStation: "C", dx: 0, dy: 10, dz: 0, length: 10),
            ReducedLeg(fromStation: "C", toStation: "D", dx: -10, dy: 0, dz: 0, length: 10),
            ReducedLeg(fromStation: "D", toStation: "A", dx: 0, dy: -9, dz: 0, length: 9)
        ]
        let result = try SurveyMath.closeLoop(legs: legs, loopStations: ["A", "B", "C", "D"])
        XCTAssertGreaterThan(result.misclosureLength, 0.5)
        let sumX = result.correctedLegs.reduce(0.0) { $0 + $1.dx }
        let sumY = result.correctedLegs.reduce(0.0) { $0 + $1.dy }
        XCTAssertEqual(sumX, 0, accuracy: 0.001)
        XCTAssertEqual(sumY, 0, accuracy: 0.001)
    }

    func test_givenShortLoop_whenClose_thenThrows() {
        XCTAssertThrowsError(try SurveyMath.closeLoop(legs: [], loopStations: ["A", "B"]))
    }

    func test_givenBacksight_whenDiscrepancy_thenCompassNearZero() {
        let delta = SurveyMath.backsightDiscrepancy(
            foresightCompass: 10,
            foresightClino: -5,
            backsightCompass: 190,
            backsightClino: 5
        )
        XCTAssertEqual(delta.compassDelta, 0, accuracy: 0.001)
        XCTAssertEqual(delta.clinoDelta, 0, accuracy: 0.001)
    }

    func test_givenInstrumentBacksights_whenGrade_thenFiveC() {
        let grade = SurveyMath.bcraGrade(compassPrecision: 1, clinoPrecision: 1, usesBacksights: true, instrumentSurvey: true)
        XCTAssertEqual(grade, "5c")
    }

    func test_givenRoughSurvey_whenGrade_thenLower() {
        let grade = SurveyMath.bcraGrade(compassPrecision: 5, clinoPrecision: 5, usesBacksights: false, instrumentSurvey: false)
        XCTAssertEqual(grade, "3b")
    }

    func test_givenLegs_whenTotalLength_thenSums() {
        let legs = [
            SurveyLeg(tripId: UUID(), fromStation: "A", toStation: "B", tapeMetres: 3, compassDegrees: 0, clinoDegrees: 0),
            SurveyLeg(tripId: UUID(), fromStation: "B", toStation: "C", tapeMetres: 4, compassDegrees: 0, clinoDegrees: 0)
        ]
        XCTAssertEqual(SurveyMath.totalLength(legs), 7, accuracy: 0.001)
    }

    func test_givenCoords_whenVerticalRange_thenMaxMinusMin() {
        let coords = [
            "A": CartesianPoint(x: 0, y: 0, z: 0),
            "B": CartesianPoint(x: 0, y: 0, z: -12)
        ]
        XCTAssertEqual(SurveyMath.verticalRange(coords: coords), 12, accuracy: 0.001)
    }

    func test_givenRope_whenRequirement_thenIncludesRebelays() {
        let rope = SurveyMath.ropeRequirement(depthMetres: 20, rebelays: 2, knotAllowance: 5)
        XCTAssertEqual(rope, 41, accuracy: 0.001)
    }

    func test_givenZeroHours_whenSurveyRate_thenZero() {
        XCTAssertEqual(SurveyMath.surveyRate(metres: 100, hours: 0), 0)
    }

    func test_givenPositiveHours_whenSurveyRate_thenQuotient() {
        XCTAssertEqual(SurveyMath.surveyRate(metres: 100, hours: 4), 25, accuracy: 0.001)
    }

    func test_givenDisconnectedLegs_whenCoordinates_thenPartial() {
        let legs = [
            ReducedLeg(fromStation: "A", toStation: "B", dx: 1, dy: 0, dz: 0, length: 1),
            ReducedLeg(fromStation: "X", toStation: "Y", dx: 1, dy: 0, dz: 0, length: 1)
        ]
        let coords = SurveyMath.stationCoordinates(from: legs)
        XCTAssertNotNil(coords["A"])
        XCTAssertNotNil(coords["B"])
    }

    func test_givenDepthProfile_whenPath_thenNegatesZ() {
        let coords = ["A": CartesianPoint(x: 0, y: 0, z: -3)]
        let profile = SurveyMath.depthProfile(coords: coords, path: ["A"])
        XCTAssertEqual(profile.first?.depth ?? -1, 3, accuracy: 0.001)
    }
}
