import XCTest
@testable import Sumpline

final class DiveTraceTests: XCTestCase {
    private let legs = [
        ReducedLeg(fromStation: "A", toStation: "B", dx: 0, dy: 0, dz: -10, length: 10),
        ReducedLeg(fromStation: "B", toStation: "C", dx: 0, dy: 0, dz: -20, length: 20)
    ]

    func test_givenTripLegs_whenSampled_thenLengthBecomesElapsedTime() {
        // Given / When
        let samples = DiveTrace.samples(legs: legs, startDepthMetres: 0, durationHours: 3)
        // Then
        XCTAssertEqual(samples.count, 3)
        XCTAssertEqual(samples[0].hours, 0, accuracy: 0.001)
        XCTAssertEqual(samples[1].hours, 1, accuracy: 0.001)
        XCTAssertEqual(samples[2].hours, 3, accuracy: 0.001)
    }

    func test_givenDescendingLegs_whenSampled_thenDepthAccumulates() {
        let samples = DiveTrace.samples(legs: legs, startDepthMetres: 0, durationHours: 3)
        XCTAssertEqual(samples[1].depthMetres, 10, accuracy: 0.001)
        XCTAssertEqual(samples[2].depthMetres, 30, accuracy: 0.001)
    }

    func test_givenStartInsideTheCave_whenSampled_thenTraceStartsThere() {
        let samples = DiveTrace.samples(legs: legs, startDepthMetres: 40, durationHours: 2)
        XCTAssertEqual(samples.first?.depthMetres ?? 0, 40, accuracy: 0.001)
        XCTAssertEqual(samples.last?.depthMetres ?? 0, 70, accuracy: 0.001)
    }

    func test_givenNoLegs_whenSampled_thenEmpty() {
        XCTAssertTrue(DiveTrace.samples(legs: [], startDepthMetres: 0, durationHours: 4).isEmpty)
    }

    func test_givenNoDuration_whenSampled_thenSingleAnchor() {
        let samples = DiveTrace.samples(legs: legs, startDepthMetres: 5, durationHours: 0)
        XCTAssertEqual(samples.count, 1)
        XCTAssertEqual(samples[0].depthMetres, 5, accuracy: 0.001)
    }

    func test_givenTrace_whenDeepest_thenLowestPoint() {
        let samples = DiveTrace.samples(legs: legs, startDepthMetres: 0, durationHours: 3)
        XCTAssertEqual(DiveTrace.deepestMetres(samples), 30, accuracy: 0.001)
    }

    func test_givenTraces_whenSpanHours_thenLongestTrip() {
        let short = DiveTrace.samples(legs: legs, startDepthMetres: 0, durationHours: 2)
        let long = DiveTrace.samples(legs: legs, startDepthMetres: 0, durationHours: 6)
        XCTAssertEqual(DiveTrace.spanHours([short, long]), 6, accuracy: 0.001)
    }

    func test_givenProbe_whenNearestTrace_thenPicksTheCloserTrip() {
        // Given two traces at different depths
        let shallow = [DiveSample(hours: 0, depthMetres: 0), DiveSample(hours: 2, depthMetres: 10)]
        let deep = [DiveSample(hours: 0, depthMetres: 50), DiveSample(hours: 2, depthMetres: 80)]
        // When
        let index = DiveTrace.nearestTraceIndex(
            to: DiveSample(hours: 2, depthMetres: 78),
            traces: [shallow, deep],
            hourSpan: 2,
            depthSpan: 80
        )
        // Then
        XCTAssertEqual(index, 1)
    }

    func test_givenZeroSpans_whenNearestTrace_thenNil() {
        XCTAssertNil(
            DiveTrace.nearestTraceIndex(
                to: DiveSample(hours: 0, depthMetres: 0),
                traces: [[DiveSample(hours: 0, depthMetres: 0)]],
                hourSpan: 0,
                depthSpan: 0
            )
        )
    }
}
