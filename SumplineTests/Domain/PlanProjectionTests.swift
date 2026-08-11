import CoreGraphics
import XCTest
@testable import Sumpline

final class PlanProjectionTests: XCTestCase {
    private let coordinates = [
        "A": CartesianPoint(x: 0, y: 0, z: 0),
        "B": CartesianPoint(x: 20, y: 0, z: -5),
        "C": CartesianPoint(x: 20, y: 10, z: -9)
    ]

    func test_givenCoordinates_whenWindow_thenSquareOverTheWidestAxis() {
        // Given / When
        let window = PlanProjection.window(coordinates: coordinates)
        // Then
        XCTAssertEqual(window.minEast, 0, accuracy: 0.001)
        XCTAssertEqual(window.minNorth, 0, accuracy: 0.001)
        XCTAssertEqual(window.span, 20, accuracy: 0.001)
    }

    func test_givenEmptyCoordinates_whenWindow_thenUnitSpan() {
        XCTAssertEqual(PlanProjection.window(coordinates: [:]).span, 1, accuracy: 0.001)
    }

    func test_givenOrigin_whenPlaced_thenBottomLeftWithNorthUp() {
        // Given
        let window = PlanProjection.window(coordinates: coordinates)
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        // When
        let point = PlanProjection.place(CartesianPoint(x: 0, y: 0, z: 0), window: window, in: rect)
        // Then
        XCTAssertEqual(Double(point.x), 0, accuracy: 0.001)
        XCTAssertEqual(Double(point.y), 100, accuracy: 0.001)
    }

    func test_givenNorthernStation_whenPlaced_thenHigherOnScreen() {
        let window = PlanProjection.window(coordinates: coordinates)
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let south = PlanProjection.place(CartesianPoint(x: 20, y: 0, z: 0), window: window, in: rect)
        let north = PlanProjection.place(CartesianPoint(x: 20, y: 10, z: 0), window: window, in: rect)
        XCTAssertLessThan(north.y, south.y)
        XCTAssertEqual(Double(north.x), 100, accuracy: 0.001)
    }

    func test_givenBearings_whenBinned_thenCountedBySector() {
        // Given / When
        let bins = PlanProjection.bearingBins([0, 30, 359])
        // Then
        XCTAssertEqual(bins.count, 12)
        XCTAssertEqual(bins[0], 1)
        XCTAssertEqual(bins[1], 1)
        XCTAssertEqual(bins[11], 1)
    }

    func test_givenNegativeBearing_whenBinned_thenWrapsAround() {
        let bins = PlanProjection.bearingBins([-10])
        XCTAssertEqual(bins[11], 1)
    }

    func test_givenZeroSectors_whenBinned_thenEmpty() {
        XCTAssertTrue(PlanProjection.bearingBins([10], sectors: 0).isEmpty)
    }

    func test_givenLegs_whenStationDegrees_thenCountsConnections() {
        // Given
        let legs = [
            ReducedLeg(fromStation: "A", toStation: "B", dx: 1, dy: 0, dz: 0, length: 1),
            ReducedLeg(fromStation: "B", toStation: "C", dx: 1, dy: 0, dz: 0, length: 1),
            ReducedLeg(fromStation: "B", toStation: "S", dx: 0, dy: 1, dz: 0, length: 1)
        ]
        // When
        let degrees = PlanProjection.stationDegrees(legs: legs)
        // Then
        XCTAssertEqual(degrees["B"], 3)
        XCTAssertEqual(degrees["A"], 1)
    }

    func test_givenWindow_whenScaleBar_thenRoundMetres() {
        let window = PlanWindow(minEast: 0, minNorth: 0, span: 100)
        XCTAssertEqual(PlanProjection.scaleBarMetres(window: window), 25, accuracy: 0.001)
    }
}
