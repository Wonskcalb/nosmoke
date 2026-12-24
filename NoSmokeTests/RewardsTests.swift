import XCTest
@testable import NoSmoke

final class RewardsTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private func day(_ n: Int) -> Date { start.addingTimeInterval(Double(n) * 86400 + 60) }

    private func state() -> AppState {
        var s = AppState()
        s.quitDate = start
        s.cigsPerDay = 10
        s.weeklySpend = 70
        return s
    }

    func testSmokeFreeLandmarkAppearsAtSevenDays() {
        XCTAssertNotEqual(state().pendingMilestone(day(2))?.kind, .smokeFree)
        XCTAssertEqual(state().pendingMilestone(day(7)), Milestone(kind: .smokeFree, value: 7))
    }

    func testCelebratingRetiresLowerLandmarksOfTheSameKind() {
        var s = state()
        let m = s.pendingMilestone(day(31))!
        XCTAssertEqual(m, Milestone(kind: .smokeFree, value: 30))
        s.celebrate(m, day(31))
        XCTAssertNotEqual(s.pendingMilestone(day(31))?.kind, .smokeFree)
        XCTAssertFalse(s.reachedMilestones(day(31)).contains { $0.kind == .smokeFree && !(s.celebrated ?? []).contains($0.id) })
    }

    func testSlipRestartsTheSmokeFreeCount() {
        var s = state()
        s.slips = [Slip(date: day(20), trigger: "")]
        XCTAssertEqual(s.smokeFreeDays(day(22)), 2)
    }

    func testPatchFreeDaysCountFromLastPatch() {
        var s = state()
        s.patches = [PatchLog(date: day(1), site: defaultSites[0])]
        XCTAssertEqual(s.patchFreeDays(day(5)), 3)
        XCTAssertTrue(s.reachedMilestones(day(5)).contains(Milestone(kind: .patchFree, value: 3)))
    }

    func testSavedLandmark() {
        // 10 cigs a day at 1 euro a cigarette: 20 euros after 20 days.
        var s = state()
        s.weeklySpend = 70
        XCTAssertTrue(s.reachedMilestones(day(21)).contains(Milestone(kind: .saved, value: 20)))
        XCTAssertFalse(s.reachedMilestones(day(10)).contains(Milestone(kind: .saved, value: 20)))
    }

    func testCheckInIsDueAWeekAfterTheLastOne() {
        var s = state()
        XCTAssertFalse(s.checkInDue(day(3)))
        XCTAssertTrue(s.checkInDue(day(8)))
        s.answerCheckIn(0, day(8))
        XCTAssertFalse(s.checkInDue(day(10)))
        XCTAssertTrue(s.checkInDue(day(16)))
    }

    func testAnswerIsIgnoredWhenNotDue() {
        var s = state()
        s.answerCheckIn(1, day(2))
        XCTAssertNil(s.checkIns)
        s.answerCheckIn(9, day(8))
        XCTAssertNil(s.checkIns)
    }
}
