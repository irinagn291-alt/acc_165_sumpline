import XCTest
@testable import Sumpline

final class RiggingElevationTests: XCTestCase {
    func test_givenTwoRebelays_whenDepths_thenSplitsPitchEvenly() {
        // Given / When
        let depths = RiggingElevation.rebelayDepths(depthMetres: 30, rebelays: 2)
        // Then
        XCTAssertEqual(depths.count, 2)
        XCTAssertEqual(depths[0], 10, accuracy: 0.001)
        XCTAssertEqual(depths[1], 20, accuracy: 0.001)
    }

    func test_givenNoRebelays_whenDepths_thenEmpty() {
        XCTAssertTrue(RiggingElevation.rebelayDepths(depthMetres: 30, rebelays: 0).isEmpty)
        XCTAssertTrue(RiggingElevation.rebelayDepths(depthMetres: 0, rebelays: 2).isEmpty)
    }

    func test_givenOneDeviation_whenDepths_thenTakesTheFirstLongestHang() {
        // Given a 30 m pitch broken by two rebelays
        // When
        let depths = RiggingElevation.deviationDepths(depthMetres: 30, rebelays: 2, deviations: 1)
        // Then
        XCTAssertEqual(depths, [5])
    }

    func test_givenTwoDeviations_whenDepths_thenSortedAndDistinct() {
        let depths = RiggingElevation.deviationDepths(depthMetres: 40, rebelays: 1, deviations: 2)
        XCTAssertEqual(depths.count, 2)
        XCTAssertEqual(depths[0], 10, accuracy: 0.001)
        XCTAssertEqual(depths[1], 30, accuracy: 0.001)
    }

    func test_givenNoDeviations_whenDepths_thenEmpty() {
        XCTAssertTrue(RiggingElevation.deviationDepths(depthMetres: 30, rebelays: 2, deviations: 0).isEmpty)
    }

    func test_givenRiggedPitch_whenRopeLine_thenRunsHeadToLandingInOrder() {
        // When
        let holds = RiggingElevation.ropeLine(depthMetres: 30, rebelays: 2, deviations: 1)
        // Then
        XCTAssertEqual(holds.map(\.role), [.head, .deviation, .rebelay, .rebelay, .landing])
        XCTAssertEqual(holds.first?.depthMetres ?? -1, 0, accuracy: 0.001)
        XCTAssertEqual(holds.last?.depthMetres ?? -1, 30, accuracy: 0.001)
    }

    func test_givenPlainPitch_whenRopeLine_thenHeadAndLandingOnly() {
        let holds = RiggingElevation.ropeLine(depthMetres: 12, rebelays: 0, deviations: 0)
        XCTAssertEqual(holds.map(\.role), [.head, .landing])
    }

    func test_givenZeroDepth_whenRopeLine_thenEmpty() {
        XCTAssertTrue(RiggingElevation.ropeLine(depthMetres: 0, rebelays: 2, deviations: 1).isEmpty)
    }

    func test_givenRebelays_whenRopeLine_thenOffsetsAlternate() {
        let holds = RiggingElevation.ropeLine(depthMetres: 30, rebelays: 2, deviations: 0)
        let rebelays = holds.filter { $0.role == .rebelay }
        XCTAssertEqual(rebelays[0].offsetMetres, 1, accuracy: 0.001)
        XCTAssertEqual(rebelays[1].offsetMetres, -1, accuracy: 0.001)
    }

    func test_givenShortBag_whenShortfall_thenMetresStillNeeded() {
        XCTAssertEqual(RiggingElevation.shortfallMetres(packedMetres: 30, requiredMetres: 41), 11, accuracy: 0.001)
    }

    func test_givenAmpleBag_whenShortfall_thenZero() {
        XCTAssertEqual(RiggingElevation.shortfallMetres(packedMetres: 50, requiredMetres: 41), 0, accuracy: 0.001)
    }

    func test_givenHolds_whenLateralSpan_thenWidestExcursion() {
        let holds = RiggingElevation.ropeLine(depthMetres: 30, rebelays: 2, deviations: 1)
        XCTAssertEqual(RiggingElevation.lateralSpanMetres(holds), 2.8, accuracy: 0.001)
    }
}
