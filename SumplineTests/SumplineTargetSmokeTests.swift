import XCTest
@testable import Sumpline

final class SumplineTargetSmokeTests: XCTestCase {
    func test_givenTestBundle_whenReadingIdentifier_thenItMatchesTheConfiguredValue() {
        let bundle = Bundle(for: SumplineTargetSmokeTests.self)
        let identifier = bundle.infoDictionary?["CFBundleIdentifier"] as? String
        XCTAssertEqual(identifier, "com.sumpline.survey.tests")
    }
}
