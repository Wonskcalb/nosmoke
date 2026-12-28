import XCTest
@testable import NoSmoke

final class PatchEndTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private func day(_ n: Int) -> Date { start.addingTimeInterval(Double(n) * 86400 + 60) }

    private func state() -> AppState {
        var s = AppState()
        s.quitDate = start
        s.patches = [PatchLog(date: day(1), site: defaultSites[0])]
        return s
    }

    func testSuggestedAfterFiveDaysWithoutAPatch() {
        let s = state()
        XCTAssertFalse(s.patchEndSuggested(day(5)))
        XCTAssertTrue(s.patchEndSuggested(day(6)))
    }

    func testPostponedForAWeek() {
        var s = state()
        s.postponePatchEnd(day(6))
        XCTAssertFalse(s.patchEndSuggested(day(12)))
        XCTAssertTrue(s.patchEndSuggested(day(13)))
    }

    func testEndingStopsRemindersAndLetsItSleep() {
        var s = state()
        s.endPatchPlan(day(6))
        XCTAssertFalse(s.patchEndSuggested(day(30)))
        XCTAssertTrue(s.patchReminderDates(from: day(7), days: 10).isEmpty)
        XCTAssertEqual(s.patchMood(day(30)), .sleeping)
    }

    func testLoggingAPatchReopensThePlan() {
        var s = state()
        s.endPatchPlan(day(6))
        s.logPatch(PatchLog(date: day(10), site: defaultSites[1]))
        XCTAssertFalse(s.patchEnded)
    }

    func testALozengeCountsAsNicotine() {
        var s = state()
        s.tablets = [day(6)]
        XCTAssertEqual(s.nicotineFreeDays(day(8)), 2)
        XCTAssertEqual(s.patchFreeDays(day(8)), 7)
    }

    func testSuggestedWhenThePlanHasRunOutAndNoPatchToday() {
        var s = state()
        s.plan = [PatchStep(mg: 7, days: 3)]
        s.patches = [PatchLog(date: day(4), site: defaultSites[0])]
        XCTAssertFalse(s.patchEndSuggested(day(4)))
        XCTAssertTrue(s.patchEndSuggested(day(5)))
    }

    func testLozengesStayUntilTwoWeeksAfterTheEnd() {
        var s = state()
        XCTAssertTrue(s.tabletsVisible(day(100)))
        s.endPatchPlan(day(10))
        XCTAssertTrue(s.tabletsVisible(day(23)))
        XCTAssertFalse(s.tabletsVisible(day(25)))
        s.tablets = [day(24)]
        XCTAssertTrue(s.tabletsVisible(day(30)))
    }

    func testPlanCanKeepTheLozenges() {
        var s = state()
        s.endPatchPlan(day(10))
        s.keepTablets = true
        XCTAssertTrue(s.tabletsVisible(day(100)))
    }
}
