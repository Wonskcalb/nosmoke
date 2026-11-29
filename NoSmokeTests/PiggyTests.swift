import XCTest
@testable import NoSmoke

final class PiggyTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private var tenDaysIn: Date { start.addingTimeInterval(10 * 86400) }

    private func state() -> AppState {
        var s = AppState()
        s.quitDate = start
        s.cigsPerDay = 10
        s.weeklySpend = 70
        return s
    }

    func testCashOutLowersThePiggyButNotTheTotal() {
        var s = state()
        XCTAssertEqual(s.piggy(tenDaysIn), 100)
        s.cashOuts = [CashOut(date: tenDaysIn, amount: 30, note: "")]
        XCTAssertEqual(s.piggy(tenDaysIn), 70)
        XCTAssertEqual(s.saved(tenDaysIn), 100)
    }

    func testPiggyNeverGoesNegative() {
        var s = state()
        s.cashOuts = [CashOut(date: tenDaysIn, amount: 100, note: "")]
        s.slips = [Slip(date: tenDaysIn, trigger: "")]
        XCTAssertEqual(s.piggy(tenDaysIn), 0)
    }

    func testCashOutAmount() {
        let s = state()
        XCTAssertEqual(s.cashOutAmount(" 12,50 ", now: tenDaysIn), 12.5)
        XCTAssertEqual(s.cashOutAmount("100", now: tenDaysIn), 100)
        for refused in ["100,01", "0", "-5", "", "abc", "nan", "inf"] {
            XCTAssertNil(s.cashOutAmount(refused, now: tenDaysIn), refused)
        }
    }

    func testEverythingShownCanBeTakenOut() {
        var s = state()
        s.weeklySpend = 20
        let now = start.addingTimeInterval(3.3 * 86400)
        s.cashOuts = [CashOut(date: now, amount: s.cashOutAmount(euroAmount(s.piggy(now)), now: now)!, note: "")]
        XCTAssertEqual(s.piggy(now), 0)
    }

    func testStateWrittenBeforeCashOutsStillLoads() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(state())) as? [String: Any])
        json["cashOuts"] = nil
        let old = try JSONDecoder().decode(AppState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(old.cashOuts)
        XCTAssertEqual(old.quitDate, start)
    }

    func testCashOutsSurviveARoundTrip() throws {
        var s = state()
        s.cashOuts = [CashOut(date: tenDaysIn, amount: 12.5, note: "un livre")]
        let back = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back.cashOuts?.first?.amount, 12.5)
        XCTAssertEqual(back.cashOuts?.first?.note, "un livre")
    }
}
