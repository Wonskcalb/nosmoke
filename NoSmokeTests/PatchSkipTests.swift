import XCTest
@testable import NoSmoke

final class PatchSkipTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Paris")!
        return c
    }()

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func state() -> AppState {
        var s = AppState()
        s.quitDate = at(1, 9)
        s.patchHour = 8
        s.patchMinute = 0
        s.patches = [PatchLog(date: at(9, 8), site: defaultSites[0])]
        return s
    }

    func testAnOldPatchIsTiredWithoutASkip() {
        XCTAssertEqual(state().patchMood(at(10, 12), calendar: cal), .tired)
    }

    func testNotTiredOnTheDaySkipped() {
        var s = state()
        s.skipPatch(at(10, 7), calendar: cal)
        XCTAssertTrue(s.patchSkipped(on: at(10, 20), calendar: cal))
        XCTAssertEqual(s.patchMood(at(10, 12), calendar: cal), .sleeping)
    }

    func testNotTiredTheDayAfterASkip() {
        var s = state()
        s.skipPatch(at(10, 7), calendar: cal)
        XCTAssertFalse(s.patchSkipped(on: at(11, 9), calendar: cal))
        XCTAssertEqual(s.patchMood(at(11, 9), calendar: cal), .sleeping)
    }

    func testTiredAgainOnceAPatchIsWornTooLongAfterTheSkip() {
        var s = state()
        s.skipPatch(at(10, 7), calendar: cal)
        s.logPatch(PatchLog(date: at(11, 8), site: s.nextSite), calendar: cal)
        XCTAssertEqual(s.patchMood(at(11, 12), calendar: cal), .flying)
        XCTAssertEqual(s.patchMood(at(12, 9), calendar: cal), .tired)
    }

    func testRotationDoesNotMoveOnASkippedDay() {
        var s = state()
        let next = s.nextSite
        XCTAssertEqual(next, defaultSites[1])
        s.skipPatch(at(10, 7), calendar: cal)
        XCTAssertEqual(s.nextSite, next)
        s.logPatch(PatchLog(date: at(11, 8), site: s.nextSite), calendar: cal)
        XCTAssertEqual(s.patches.last?.site, defaultSites[1])
        XCTAssertEqual(s.nextSite, defaultSites[2])
    }

    func testCannotSkipADayThatAlreadyHasAPatch() {
        var s = state()
        s.skipPatch(at(9, 20), calendar: cal)
        XCTAssertFalse(s.patchSkipped(on: at(9, 20), calendar: cal))
        XCTAssertNil(s.patchSkips)
    }

    func testSkippingTwiceKeepsOneEntry() {
        var s = state()
        s.skipPatch(at(10, 7), calendar: cal)
        s.skipPatch(at(10, 9), calendar: cal)
        XCTAssertEqual(s.patchSkips?.count, 1)
    }

    func testUndoAndLoggingAPatchClearTheSkip() {
        var s = state()
        s.skipPatch(at(10, 7), calendar: cal)
        s.unskipPatch(at(10, 12), calendar: cal)
        XCTAssertFalse(s.patchSkipped(on: at(10, 12), calendar: cal))

        s.skipPatch(at(10, 7), calendar: cal)
        s.logPatch(PatchLog(date: at(10, 10), site: s.nextSite), calendar: cal)
        XCTAssertFalse(s.patchSkipped(on: at(10, 12), calendar: cal))
        XCTAssertEqual(s.patchMood(at(10, 12), calendar: cal), .flying)
    }

    func testReminderIsLeftOutOnASkippedDay() {
        var s = state()
        s.skipPatch(at(10, 7), calendar: cal)
        XCTAssertEqual(s.patchReminderDates(from: at(10, 7), days: 3, calendar: cal), [at(11, 8), at(12, 8)])
    }

    func testReminderStartsTodayOnlyIfPatchTimeIsAhead() {
        let s = state()
        XCTAssertEqual(s.patchReminderDates(from: at(10, 7, 59), days: 2, calendar: cal), [at(10, 8), at(11, 8)])
        XCTAssertEqual(s.patchReminderDates(from: at(10, 8), days: 2, calendar: cal), [at(11, 8)])
    }

    func testSkipLeavesStepCounterAndPiggyAlone() {
        var s = state()
        let now = at(10, 12)
        let step = stepInfo(plan: s.plan, start: s.quitDate, now: now, calendar: cal)
        let piggy = s.piggy(now), stats = s.journalStats(now, calendar: cal)
        s.skipPatch(at(10, 7), calendar: cal)
        XCTAssertEqual(stepInfo(plan: s.plan, start: s.quitDate, now: now, calendar: cal), step)
        XCTAssertEqual(step?.day, 10)
        XCTAssertEqual(s.piggy(now), piggy)
        XCTAssertEqual(s.journalStats(now, calendar: cal), stats)
    }

    func testStateWrittenBeforeSkipsStillLoads() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(state())) as? [String: Any])
        json["patchSkips"] = nil
        let old = try JSONDecoder().decode(AppState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(old.patchSkips)
        XCTAssertFalse(old.patchSkipped(on: at(10, 12), calendar: cal))
    }

    func testSkipsSurviveARoundTrip() throws {
        var s = state()
        s.skipPatch(at(10, 7), calendar: cal)
        let back = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(s))
        XCTAssertTrue(back.patchSkipped(on: at(10, 7), calendar: cal))
    }
}
