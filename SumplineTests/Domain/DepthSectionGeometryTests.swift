import CoreGraphics
import XCTest
@testable import Sumpline

final class DepthSectionGeometryTests: XCTestCase {
    func test_givenAwkwardInterval_whenNiceStep_thenClimbsTheLadder() {
        // Given / When
        let step = DepthSectionGeometry.niceStep(21.6)
        // Then
        XCTAssertEqual(step, 25, accuracy: 0.0001)
    }

    func test_givenSmallInterval_whenNiceStep_thenUnitScale() {
        XCTAssertEqual(DepthSectionGeometry.niceStep(0.8), 1, accuracy: 0.0001)
        XCTAssertEqual(DepthSectionGeometry.niceStep(3), 5, accuracy: 0.0001)
    }

    func test_givenNonPositiveInterval_whenNiceStep_thenFallsBackToOne() {
        XCTAssertEqual(DepthSectionGeometry.niceStep(0), 1, accuracy: 0.0001)
        XCTAssertEqual(DepthSectionGeometry.niceStep(-4), 1, accuracy: 0.0001)
    }

    func test_givenPrototypeDepth_whenDepthTicks_thenReadsZeroToHundred() {
        // Given a cave bottoming out at 86.4 m
        // When
        let ticks = DepthSectionGeometry.depthTicks(deepestMetres: 86.4)
        // Then
        XCTAssertEqual(ticks, [0, 25, 50, 75, 100])
    }

    func test_givenShallowCave_whenDepthTicks_thenScaleShrinks() {
        let ticks = DepthSectionGeometry.depthTicks(deepestMetres: 12)
        XCTAssertEqual(ticks, [0, 5, 10, 15])
    }

    func test_givenFortyMetreRift_whenDepthTicks_thenDoesNotDoubleTheBoard() {
        let ticks = DepthSectionGeometry.depthTicks(deepestMetres: 40.3)
        XCTAssertEqual(ticks.last ?? -1, 50, accuracy: 0.001)
        XCTAssertLessThanOrEqual(ticks.last ?? 0, 40.3 * 1.25 + 0.1)
    }

    func test_givenNoDepth_whenDepthTicks_thenSingleZero() {
        XCTAssertEqual(DepthSectionGeometry.depthTicks(deepestMetres: 0), [0])
    }

    func test_givenTicks_whenLabelled_thenUsesMinusSign() {
        XCTAssertEqual(DepthSectionGeometry.tickLabel(0), "0")
        XCTAssertEqual(DepthSectionGeometry.tickLabel(25), "\u{2212}25")
        XCTAssertEqual(DepthSectionGeometry.tickLabel(12.5), "\u{2212}12.5")
    }

    func test_givenNodesAndBranches_whenFrame_thenSpansTheWidestReach() {
        // Given
        let main = [
            SectionNode(station: "A", alongMetres: 0, depthMetres: 0),
            SectionNode(station: "B", alongMetres: 40, depthMetres: 30)
        ]
        let branches = [
            SectionBranch(parent: "A", nodes: [SectionNode(station: "S", alongMetres: 60, depthMetres: 10)])
        ]
        // When
        let frame = DepthSectionGeometry.frame(mainLine: main, branches: branches)
        // Then
        XCTAssertEqual(frame.alongSpan, 60, accuracy: 0.0001)
        XCTAssertEqual(frame.depthTicks, [0, 10, 20, 30])
        XCTAssertEqual(frame.depthSpan, 30, accuracy: 0.0001)
    }

    func test_givenMidwayNode_whenPlotted_thenLandsAtRectCentre() {
        // Given
        let frame = SectionFrame(alongSpan: 100, depthTicks: [0, 25, 50, 75, 100])
        let rect = CGRect(x: 0, y: 0, width: 200, height: 400)
        // When
        let point = DepthSectionGeometry.plot(
            SectionNode(station: "M", alongMetres: 50, depthMetres: 50),
            frame: frame,
            in: rect
        )
        // Then
        XCTAssertEqual(point.x, 100, accuracy: 0.001)
        XCTAssertEqual(point.y, 200, accuracy: 0.001)
    }

    func test_givenOffsetRect_whenPlotted_thenRespectsScaleColumn() {
        let frame = SectionFrame(alongSpan: 50, depthTicks: [0, 50])
        let rect = CGRect(x: 46, y: 14, width: 100, height: 200)
        let point = DepthSectionGeometry.plot(
            SectionNode(station: "T", alongMetres: 50, depthMetres: 50),
            frame: frame,
            in: rect
        )
        XCTAssertEqual(point.x, 146, accuracy: 0.001)
        XCTAssertEqual(point.y, 214, accuracy: 0.001)
    }

    func test_givenDeepestTick_whenOffset_thenSitsOnTheRectFloor() {
        let frame = SectionFrame(alongSpan: 10, depthTicks: [0, 50, 100])
        let rect = CGRect(x: 0, y: 10, width: 100, height: 300)
        XCTAssertEqual(DepthSectionGeometry.tickOffset(100, frame: frame, in: rect), 310, accuracy: 0.001)
        XCTAssertEqual(DepthSectionGeometry.tickOffset(0, frame: frame, in: rect), 10, accuracy: 0.001)
    }

    func test_givenTapNearStation_whenNearestNode_thenReturnsIt() {
        // Given
        let frame = SectionFrame(alongSpan: 100, depthTicks: [0, 100])
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let nodes = [
            SectionNode(station: "A", alongMetres: 0, depthMetres: 0),
            SectionNode(station: "B", alongMetres: 100, depthMetres: 100)
        ]
        // When
        let hit = DepthSectionGeometry.nearestNode(to: CGPoint(x: 96, y: 97), among: nodes, frame: frame, in: rect)
        // Then
        XCTAssertEqual(hit?.station, "B")
    }

    func test_givenTapFarFromEverything_whenNearestNode_thenNil() {
        let frame = SectionFrame(alongSpan: 100, depthTicks: [0, 100])
        let rect = CGRect(x: 0, y: 0, width: 400, height: 400)
        let nodes = [SectionNode(station: "A", alongMetres: 0, depthMetres: 0)]
        XCTAssertNil(
            DepthSectionGeometry.nearestNode(to: CGPoint(x: 380, y: 380), among: nodes, frame: frame, in: rect)
        )
    }
}
