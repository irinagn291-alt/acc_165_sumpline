import CoreGraphics
import XCTest
@testable import Sumpline

final class CompassDialTests: XCTestCase {
    private let centre = CGPoint(x: 100, y: 100)

    func test_givenDragStraightUp_whenBearing_thenNorth() {
        // Given / When
        let bearing = CompassDial.bearing(at: CGPoint(x: 100, y: 40), centre: centre)
        // Then
        XCTAssertEqual(bearing, 0, accuracy: 0.001)
    }

    func test_givenDragRight_whenBearing_thenEast() {
        XCTAssertEqual(CompassDial.bearing(at: CGPoint(x: 160, y: 100), centre: centre), 90, accuracy: 0.001)
    }

    func test_givenDragDown_whenBearing_thenSouth() {
        XCTAssertEqual(CompassDial.bearing(at: CGPoint(x: 100, y: 160), centre: centre), 180, accuracy: 0.001)
    }

    func test_givenDragLeft_whenBearing_thenWestNotNegative() {
        XCTAssertEqual(CompassDial.bearing(at: CGPoint(x: 40, y: 100), centre: centre), 270, accuracy: 0.001)
    }

    func test_givenDragOnCentre_whenBearing_thenZero() {
        XCTAssertEqual(CompassDial.bearing(at: centre, centre: centre), 0, accuracy: 0.001)
    }

    func test_givenDragAboveHorizon_whenClino_thenPositive() {
        XCTAssertEqual(CompassDial.clino(at: CGPoint(x: 150, y: 50), centre: centre), 45, accuracy: 0.001)
    }

    func test_givenDragBelowHorizon_whenClino_thenNegative() {
        XCTAssertEqual(CompassDial.clino(at: CGPoint(x: 150, y: 150), centre: centre), -45, accuracy: 0.001)
    }

    func test_givenDragStraightDown_whenClino_thenClampedToVertical() {
        XCTAssertEqual(CompassDial.clino(at: CGPoint(x: 100, y: 200), centre: centre), -90, accuracy: 0.01)
    }

    func test_givenReading_whenSnapped_thenRoundsToInstrumentPrecision() {
        XCTAssertEqual(CompassDial.snap(117.4, to: 1), 117, accuracy: 0.001)
        XCTAssertEqual(CompassDial.snap(13, to: 5), 15, accuracy: 0.001)
        XCTAssertEqual(CompassDial.snap(13, to: 0), 13, accuracy: 0.001)
    }

    func test_givenOutOfRangeBearing_whenNormalized_thenWrapsIntoACircle() {
        XCTAssertEqual(CompassDial.normalizedBearing(-10), 350, accuracy: 0.001)
        XCTAssertEqual(CompassDial.normalizedBearing(400), 40, accuracy: 0.001)
    }

    func test_givenNorthBearing_whenSpokeEnd_thenStraightUp() {
        let end = CompassDial.spokeEnd(bearingDegrees: 0, centre: centre, radius: 20)
        XCTAssertEqual(Double(end.x), 100, accuracy: 0.001)
        XCTAssertEqual(Double(end.y), 80, accuracy: 0.001)
    }

    func test_givenLevelClino_whenArcEnd_thenDueRight() {
        let end = CompassDial.arcEnd(clinoDegrees: 0, centre: centre, radius: 20)
        XCTAssertEqual(Double(end.x), 120, accuracy: 0.001)
        XCTAssertEqual(Double(end.y), 100, accuracy: 0.001)
    }

    func test_givenSteepClino_whenArcEnd_thenClampedAtVertical() {
        let end = CompassDial.arcEnd(clinoDegrees: -140, centre: centre, radius: 20)
        XCTAssertEqual(Double(end.y), 120, accuracy: 0.001)
    }

    func test_givenForesight_whenExpectedBacksight_thenReversedPair() {
        let pair = CompassDial.expectedBacksight(compassDegrees: 10, clinoDegrees: -5)
        XCTAssertEqual(pair.compass, 190, accuracy: 0.001)
        XCTAssertEqual(pair.clino, 5, accuracy: 0.001)
    }
}
