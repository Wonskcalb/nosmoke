import XCTest
@testable import NoSmoke

final class JournalStatsTests: XCTestCase {
    func testStats() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let h: TimeInterval = 3600
        var s = AppState()
        s.quitDate = now.addingTimeInterval(-30 * 86400)
        s.cravings = [
            Craving(date: now.addingTimeInterval(-1 * h), intensity: 2, trigger: ""),
            Craving(date: now.addingTimeInterval(-50 * h), intensity: 4, trigger: ""),
            Craving(date: now.addingTimeInterval(-9 * 86400), intensity: 3, trigger: ""),
            Craving(date: now.addingTimeInterval(-10 * 86400), intensity: 3, trigger: ""),
        ]
        s.slips = [Slip(date: now.addingTimeInterval(-50 * h + 1800), trigger: "")]
        s.cashOuts = [CashOut(date: now, amount: 12.5, note: "")]

        let st = s.journalStats(now, calendar: cal)
        XCTAssertEqual(st.lastWeek, 2)
        XCTAssertEqual(st.weekBefore, 2)
        XCTAssertEqual(st.overcomePercent, 75)
        XCTAssertEqual(st.smokeFreeDays, 2)
        XCTAssertEqual(st.cashedOut, 12.5)
        XCTAssertEqual(st.perDay.count, 7)
        XCTAssertEqual(st.perDay.reduce(0, +), 2)
        XCTAssertEqual(st.perDay.last, 1)
    }

    func testNoCravingsHasNoPercent() {
        XCTAssertNil(AppState().journalStats(.now).overcomePercent)
    }
}
