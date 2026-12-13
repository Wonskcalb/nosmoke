import XCTest
@testable import NoSmoke

final class PatchSitesTests: XCTestCase {
    private let cal = Calendar(identifier: .gregorian)

    private func day(_ d: Int) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: 8))!
    }

    private func state(worn: [String] = []) -> AppState {
        var s = AppState()
        s.patches = worn.enumerated().map { PatchLog(date: day($0.offset + 1), site: $0.element) }
        return s
    }

    func testStartsWithTheDefaultList() {
        XCTAssertEqual(AppState().sites, defaultSites)
        XCTAssertNil(AppState().patchSites)
    }

    func testOldStateWithoutTheKeyStillDecodes() throws {
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(AppState())) as! [String: Any]
        json.removeValue(forKey: "patchSites")
        let s = try JSONDecoder().decode(AppState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(s.sites, defaultSites)
    }

    func testCustomListSurvivesEncoding() throws {
        var s = AppState()
        s.addSite("Épaule")
        let back = try JSONDecoder().decode(AppState.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back.sites, defaultSites + ["Épaule"])
    }

    func testAddTrimsAndRefusesDuplicatesAndBlanks() {
        var s = AppState()
        XCTAssertTrue(s.addSite("  Cuisse   gauche "))
        XCTAssertEqual(s.sites.last, "Cuisse gauche")
        XCTAssertFalse(s.addSite("cuisse GAUCHE"))
        XCTAssertFalse(s.addSite("bras gauche"))
        XCTAssertFalse(s.addSite("   "))
        XCTAssertEqual(s.sites.count, defaultSites.count + 1)
    }

    func testRemovingSitesLeavesHistoryUntouched() {
        var s = state(worn: [defaultSites[0], defaultSites[1], defaultSites[2]])
        s.removeSites([defaultSites[1], defaultSites[2]])
        XCTAssertEqual(s.patches.map(\.site), Array(defaultSites[0...2]))
        XCTAssertFalse(s.sites.contains(defaultSites[1]))
    }

    func testTheLastSiteCannotBeRemoved() {
        var s = AppState()
        s.removeSites(Set(defaultSites))
        XCTAssertEqual(s.sites, defaultSites)
        s.patchSites = ["Dos"]
        s.removeSites(["Dos"])
        XCTAssertEqual(s.sites, ["Dos"])
    }

    func testRotationFollowsTheLastPatchThroughANewOrder() {
        var s = state(worn: ["Bras gauche"])
        XCTAssertEqual(s.nextSite, "Bras droit")
        s.moveSites(from: IndexSet(integer: 2), to: 1) // Hanche gauche goes second
        XCTAssertEqual(Array(s.sites.prefix(3)), ["Bras gauche", "Hanche gauche", "Bras droit"])
        XCTAssertEqual(s.nextSite, "Hanche gauche")
    }

    func testMoveToTheEnd() {
        var s = AppState()
        s.moveSites(from: IndexSet(integer: 0), to: s.sites.count)
        XCTAssertEqual(s.sites.last, "Bras gauche")
        XCTAssertEqual(s.sites.first, "Bras droit")
    }

    func testRotationWrapsAroundACustomList() {
        var s = state(worn: ["Dos droit"])
        s.patchSites = ["A", "Dos droit", "B"]
        XCTAssertEqual(s.nextSite, "B")
        s.patches.append(PatchLog(date: day(9), site: "B"))
        XCTAssertEqual(s.nextSite, "A")
    }

    func testRemovingTheLastUsedSiteGoesToTheOneUnusedLongest() {
        var s = state(worn: ["Bras gauche", "Bras droit", "Hanche gauche"])
        s.removeSites(["Hanche gauche"])
        XCTAssertEqual(s.nextSite, "Hanche droite") // never used, first in order
        s.patches.append(PatchLog(date: day(9), site: s.nextSite))
        s.patches.append(PatchLog(date: day(10), site: "Dos gauche"))
        s.removeSites(["Dos gauche"])
        XCTAssertEqual(s.nextSite, "Dos droit")
    }

    func testAllUsedSitesGoToTheOldestOne() {
        var s = state(worn: ["A", "B", "C"])
        s.patchSites = ["C", "B", "X"]
        s.patches = state(worn: ["C", "B", "Z"]).patches
        XCTAssertEqual(s.nextSite, "X")
        s.patchSites = ["C", "B"]
        XCTAssertEqual(s.nextSite, "C")
    }

    func testResetGoesBackToDefault() {
        var s = AppState()
        s.addSite("Épaule")
        s.resetSites()
        XCTAssertEqual(s.sites, defaultSites)
    }

    func testASkippedDayDoesNotMoveTheRotationWithACustomList() {
        var s = state(worn: ["Bras gauche"])
        s.patchSites = ["Bras gauche", "Épaule", "Dos"]
        s.skipPatch(day(2), calendar: cal)
        XCTAssertEqual(s.nextSite, "Épaule")
        s.logPatch(PatchLog(date: day(3), site: s.nextSite), calendar: cal)
        XCTAssertEqual(s.nextSite, "Dos")
    }
}
