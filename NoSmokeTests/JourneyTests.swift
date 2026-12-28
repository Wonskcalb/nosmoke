import XCTest
@testable import NoSmoke

final class JourneyTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private func day(_ n: Int) -> Date { start.addingTimeInterval(Double(n) * 86400 + 60) }

    private func state() -> AppState {
        var s = AppState()
        s.quitDate = start
        return s
    }

    func testSuggestedAtOneYearAndAgainAMonthAfterLater() {
        var s = state()
        XCTAssertFalse(s.journeyEndSuggested(day(364)))
        XCTAssertTrue(s.journeyEndSuggested(day(365)))
        s.postponeJourneyEnd(day(365))
        XCTAssertFalse(s.journeyEndSuggested(day(390)))
        XCTAssertTrue(s.journeyEndSuggested(day(396)))
    }

    func testSlipRestartsTheYear() {
        var s = state()
        s.slips = [Slip(date: day(300), trigger: "")]
        XCTAssertFalse(s.journeyEndSuggested(day(400)))
    }

    func testLightModeKeepsOnlyTheCheckIn() {
        var s = state()
        s.chooseLightMode(day(365))
        XCTAssertTrue(s.remindersAllowed)
        XCTAssertFalse(s.patchRemindersAllowed)
        XCTAssertFalse(s.journeyEndSuggested(day(500)))
        XCTAssertNil(s.pendingMilestone(day(500)))
    }

    func testEndingTheJourneyCutsEveryReminder() {
        var s = state()
        s.endJourney(day(365))
        XCTAssertFalse(s.remindersAllowed)
        XCTAssertFalse(s.patchRemindersAllowed)
        XCTAssertTrue(s.patchEnded)
        XCTAssertFalse(s.journeyEndSuggested(day(600)))
    }

    func testRecap() {
        var s = state()
        s.cravings = [Craving(date: day(10), intensity: 2, trigger: "")]
        s.checkIns = [CheckIn(date: day(8), mood: 0), CheckIn(date: day(16), mood: 2)]
        let r = s.journeyRecap(day(365))
        XCTAssertEqual(r.smokeFreeDays, 365)
        XCTAssertEqual(r.cravings, 1)
        XCTAssertEqual(r.goodWeeks, 1)
    }
}
