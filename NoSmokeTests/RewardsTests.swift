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
        XCTAssertEqual(s.patchFreeDays(day(5)), 4)
        XCTAssertTrue(s.reachedMilestones(day(5)).contains(Milestone(kind: .patchFree, value: 3)))
    }

    func testSavedLandmark() {
        // 10 cigs a day at 1 euro a cigarette: 10 euros a day, so 20 euros after 2 days.
        var s = state()
        s.weeklySpend = 70
        XCTAssertTrue(s.reachedMilestones(day(3)).contains(Milestone(kind: .saved, value: 20)))
        XCTAssertFalse(s.reachedMilestones(day(1)).contains(Milestone(kind: .saved, value: 20)))
    }

    func testEveryLandmarkHasItsOwnMessage() {
        let all = smokeFreeLandmarks.map { Milestone(kind: .smokeFree, value: $0) }
            + patchFreeLandmarks.map { Milestone(kind: .patchFree, value: $0) }
            + savedLandmarks.map { Milestone(kind: .saved, value: $0) }
        let fallback = Milestone(kind: .saved, value: 1).message
        for m in all { XCTAssertNotEqual(m.message, fallback, m.id) }
        XCTAssertEqual(Set(all.map(\.message)).count, all.count)
    }
}
