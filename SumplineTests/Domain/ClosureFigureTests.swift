import CoreGraphics
import XCTest
@testable import Sumpline

final class ClosureFigureTests: XCTestCase {
    private func misclosedSquare() throws -> LoopClosureResult {
        let legs = [
            ReducedLeg(fromStation: "A", toStation: "B", dx: 10, dy: 0, dz: 0, length: 10),
            ReducedLeg(fromStation: "B", toStation: "C", dx: 0, dy: 10, dz: 0, length: 10),
            ReducedLeg(fromStation: "C", toStation: "D", dx: -10, dy: 0, dz: 0, length: 10),
            ReducedLeg(fromStation: "D", toStation: "A", dx: 0, dy: -9, dz: 0, length: 9)
        ]
        return try SurveyMath.closeLoop(legs: legs, loopStations: ["A", "B", "C", "D"])
    }

    func test_givenMisclosedLoop_whenOutline_thenEndsOnTheMisclosure() throws {
        // Given
        let result = try misclosedSquare()
        // When
        let outline = ClosureFigure.outline(result: result)
        // Then
        XCTAssertEqual(outline.count, 5)
        XCTAssertEqual(Double(outline[1].x), 10, accuracy: 0.001)
        XCTAssertEqual(Double(outline.last?.y ?? 0), 1, accuracy: 0.001)
    }

    func test_givenMisclosedLoop_whenCorrectedOutline_thenReturnsToOrigin() throws {
        let result = try misclosedSquare()
        let outline = ClosureFigure.correctedOutline(result: result)
        XCTAssertEqual(Double(outline.last?.x ?? 9), 0, accuracy: 0.001)
        XCTAssertEqual(Double(outline.last?.y ?? 9), 0, accuracy: 0.001)
    }

    func test_givenHorizontalError_whenEllipse_thenMajorAxisFollowsIt() throws {
        // Given
        let result = try misclosedSquare()
        // When
        let ellipse = ClosureFigure.ellipse(result: result)
        // Then
        XCTAssertEqual(ellipse.semiMajorMetres, 1, accuracy: 0.001)
        XCTAssertEqual(ellipse.semiMinorMetres, 0, accuracy: 0.001)
        XCTAssertEqual(ellipse.rotationRadians, .pi / 2, accuracy: 0.001)
    }

    func test_givenVerticalError_whenEllipse_thenAxesSwapAndRotate() {
        // Given a loop that only fails to close in depth
        let result = LoopClosureResult(
            loopStations: ["A", "B", "C"],
            misclosureX: 0.2,
            misclosureY: 0,
            misclosureZ: 3,
            misclosureLength: 3.006,
            totalLoopLength: 60,
            correctedLegs: [],
            relativeError: 0.05
        )
        // When
        let ellipse = ClosureFigure.ellipse(result: result)
        // Then
        XCTAssertEqual(ellipse.semiMajorMetres, 3, accuracy: 0.001)
        XCTAssertEqual(ellipse.semiMinorMetres, 0.2, accuracy: 0.001)
        XCTAssertEqual(ellipse.rotationRadians, .pi / 2, accuracy: 0.001)
    }

    func test_givenSmallErrorAgainstBigLoop_whenExaggeration_thenMagnifies() throws {
        let result = try misclosedSquare()
        XCTAssertEqual(ClosureFigure.exaggeration(result: result), 2.2, accuracy: 0.001)
    }

    func test_givenNoError_whenExaggeration_thenUnity() {
        let result = LoopClosureResult(
            loopStations: ["A", "B", "C"],
            misclosureX: 0,
            misclosureY: 0,
            misclosureZ: 0,
            misclosureLength: 0,
            totalLoopLength: 30,
            correctedLegs: [],
            relativeError: 0
        )
        XCTAssertEqual(ClosureFigure.exaggeration(result: result), 1, accuracy: 0.001)
    }

    func test_givenPoints_whenSpan_thenWidestSide() {
        let span = ClosureFigure.span([CGPoint(x: -5, y: 0), CGPoint(x: 5, y: 2)])
        XCTAssertEqual(span, 10, accuracy: 0.001)
    }

    func test_givenRelativeErrors_whenVerdict_thenGradedByTightness() {
        XCTAssertEqual(ClosureFigure.verdict(relativeError: 0.001), "Within grade 5")
        XCTAssertEqual(ClosureFigure.verdict(relativeError: 0.01), "Acceptable")
        XCTAssertEqual(ClosureFigure.verdict(relativeError: 0.05), "Resurvey advised")
    }
}
