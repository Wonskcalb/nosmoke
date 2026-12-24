import XCTest
@testable import NoSmoke

final class CheckInTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private func day(_ n: Int) -> Date { start.addingTimeInterval(Double(n) * 86400 + 60) }

    private func state() -> AppState {
        var s = AppState()
        s.quitDate = start
        return s
    }

    func testDueAWeekAfterTheLastAnswer() {
        var s = state()
        XCTAssertFalse(s.checkInDue(day(3)))
        XCTAssertTrue(s.checkInDue(day(8)))
        s.answerCheckIn(0, day(8))
        XCTAssertFalse(s.checkInDue(day(10)))
        XCTAssertTrue(s.checkInDue(day(16)))
    }

    func testAnswerIsIgnoredWhenNotDueOrOutOfRange() {
        var s = state()
        s.answerCheckIn(1, day(2))
        XCTAssertNil(s.checkIns)
        s.answerCheckIn(9, day(8))
        XCTAssertNil(s.checkIns)
    }

    func testRecapCountsOnlyTheLastSevenDays() {
        var s = state()
        s.cravings = [Craving(date: day(1), intensity: 2, trigger: ""), Craving(date: day(9), intensity: 2, trigger: "")]
        XCTAssertTrue(s.weekRecap(day(10)).contains("1 envie traversée"))
        XCTAssertTrue(state().weekRecap(day(10)).contains("aucune envie"))
    }
}
