import XCTest
@testable import NoSmoke

final class PlantStageTests: XCTestCase {
    func testStagesFollowTheLandmarks() {
        XCTAssertEqual(plantStage(days: 0), 1)
        XCTAssertEqual(plantStage(days: 2.9), 1)
        XCTAssertEqual(plantStage(days: 3), 2)
        XCTAssertEqual(plantStage(days: 14), 3)
        XCTAssertEqual(plantStage(days: 30), 4)
        XCTAssertEqual(plantStage(days: 89), 4)
        XCTAssertEqual(plantStage(days: 90), 5)
        XCTAssertEqual(plantStage(days: 180), 6)
        XCTAssertEqual(plantStage(days: 365), 7)
        XCTAssertEqual(plantStage(days: 2000), 7)
    }
}
