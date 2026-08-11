import XCTest
@testable import Sumpline

final class SectionTraverseTests: XCTestCase {
    private let legs = [
        ReducedLeg(fromStation: "A", toStation: "B", dx: 30, dy: 0, dz: -10, length: 31.6),
        ReducedLeg(fromStation: "B", toStation: "C", dx: 40, dy: 0, dz: -20, length: 44.7),
        ReducedLeg(fromStation: "B", toStation: "S", dx: 0, dy: 15, dz: -5, length: 15.8)
    ]

    private let coordinates = [
        "A": CartesianPoint(x: 0, y: 0, z: 0),
        "B": CartesianPoint(x: 30, y: 0, z: -10),
        "C": CartesianPoint(x: 70, y: 0, z: -30),
        "S": CartesianPoint(x: 30, y: 15, z: -15)
    ]

    func test_givenCoordinates_whenEntrance_thenShallowestStation() {
        // Given / When
        let entrance = SectionTraverse.entrance(coordinates: coordinates)
        // Then
        XCTAssertEqual(entrance, "A")
    }

    func test_givenNoCoordinates_whenEntrance_thenNil() {
        XCTAssertNil(SectionTraverse.entrance(coordinates: [:]))
    }

    func test_givenLegs_whenTree_thenAlongIsHorizontalRun() {
        // When
        let tree = SectionTraverse.tree(legs: legs, coordinates: coordinates, entrance: "A")
        // Then
        XCTAssertEqual(tree.alongMetres["A"] ?? -1, 0, accuracy: 0.001)
        XCTAssertEqual(tree.alongMetres["B"] ?? -1, 30, accuracy: 0.001)
        XCTAssertEqual(tree.alongMetres["C"] ?? -1, 70, accuracy: 0.001)
        XCTAssertEqual(tree.alongMetres["S"] ?? -1, 45, accuracy: 0.001)
    }

    func test_givenLegs_whenTree_thenDepthIsMeasuredFromEntrance() {
        let tree = SectionTraverse.tree(legs: legs, coordinates: coordinates, entrance: "A")
        XCTAssertEqual(tree.depthMetres["C"] ?? -1, 30, accuracy: 0.001)
        XCTAssertEqual(tree.depthMetres["S"] ?? -1, 15, accuracy: 0.001)
        XCTAssertEqual(tree.parents["S"], "B")
    }

    func test_givenTree_whenDeepest_thenBottomOfTheSystem() {
        let tree = SectionTraverse.tree(legs: legs, coordinates: coordinates, entrance: "A")
        XCTAssertEqual(SectionTraverse.deepest(in: tree), "C")
    }

    func test_givenTree_whenChain_thenRootFirst() {
        let tree = SectionTraverse.tree(legs: legs, coordinates: coordinates, entrance: "A")
        let chain = SectionTraverse.chain(to: "S", tree: tree)
        XCTAssertEqual(chain.map(\.station), ["A", "B", "S"])
    }

    func test_givenSurvey_whenMainLine_thenDescendsToTheDeepestStation() {
        // When
        let main = SectionTraverse.mainLine(legs: legs, coordinates: coordinates)
        // Then
        XCTAssertEqual(main.map(\.station), ["A", "B", "C"])
        XCTAssertEqual(main.last?.depthMetres ?? 0, 30, accuracy: 0.001)
    }

    func test_givenMainLine_whenMonotonic_thenAlongAndDepthBothGrow() {
        let main = SectionTraverse.mainLine(legs: legs, coordinates: coordinates)
        for index in 1..<main.count {
            XCTAssertGreaterThan(main[index].alongMetres, main[index - 1].alongMetres)
            XCTAssertGreaterThan(main[index].depthMetres, main[index - 1].depthMetres)
        }
    }

    func test_givenSurvey_whenBranches_thenSidePassageHangsOffItsStation() {
        // Given
        let main = SectionTraverse.mainLine(legs: legs, coordinates: coordinates)
        // When
        let branches = SectionTraverse.branches(legs: legs, coordinates: coordinates, mainLine: main)
        // Then
        XCTAssertEqual(branches.count, 1)
        XCTAssertEqual(branches.first?.parent, "B")
        XCTAssertEqual(branches.first?.nodes.map(\.station), ["S"])
    }

    func test_givenTwoStationBranch_whenBranches_thenChainsBothNodes() {
        // Given
        var extended = legs
        extended.append(ReducedLeg(fromStation: "S", toStation: "S2", dx: 0, dy: 12, dz: -4, length: 12.6))
        var places = coordinates
        places["S2"] = CartesianPoint(x: 30, y: 27, z: -19)
        // When
        let main = SectionTraverse.mainLine(legs: extended, coordinates: places)
        let branches = SectionTraverse.branches(legs: extended, coordinates: places, mainLine: main)
        // Then
        XCTAssertEqual(branches.first?.nodes.map(\.station), ["S", "S2"])
    }

    func test_givenStations_whenEdgeKey_thenOrderIndependent() {
        XCTAssertEqual(SectionTraverse.edgeKey("A", "B"), SectionTraverse.edgeKey("B", "A"))
        XCTAssertNotEqual(SectionTraverse.edgeKey("A", "B"), SectionTraverse.edgeKey("A", "C"))
    }

    func test_givenMainLine_whenTrunkEdges_thenOnePerSegment() {
        let main = SectionTraverse.mainLine(legs: legs, coordinates: coordinates)
        let trunk = SectionTraverse.trunkEdges(mainLine: main)
        XCTAssertEqual(trunk.count, 2)
        XCTAssertTrue(trunk.contains(SectionTraverse.edgeKey("A", "B")))
        XCTAssertFalse(trunk.contains(SectionTraverse.edgeKey("B", "S")))
    }

    func test_givenSingleStation_whenTrunkEdges_thenEmpty() {
        let single = [SectionNode(station: "A", alongMetres: 0, depthMetres: 0)]
        XCTAssertTrue(SectionTraverse.trunkEdges(mainLine: single).isEmpty)
    }
}
