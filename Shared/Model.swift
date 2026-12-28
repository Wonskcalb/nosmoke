import Foundation

struct PatchStep: Codable, Hashable, Identifiable {
    var id = UUID()
    var mg: Int
    var days: Int
}

struct PatchLog: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var site: String
}

struct Craving: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var intensity: Int
    var trigger: String
}

struct Slip: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var trigger: String
}

struct CashOut: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var amount: Double
    var note: String
}

struct AppState: Codable {
    var onboarded: Bool?
    var quitDate = Date()
    var plan = defaultPlan(startingAt: 21)
    var patchHour = 8
    var patchMinute = 0
    var tabletCap = 12
    var cigsPerDay = 10
    var weeklySpend = 20.0
    var patches: [PatchLog] = []
    var tablets: [Date] = []
    var cravings: [Craving] = []
    var slips: [Slip] = []
    // Must stay optional: synthesized decoding rejects a missing key, and older state.json files have none.
    var cashOuts: [CashOut]?
    // Days marked "no patch today", stored as the moment the user said so. Optional for the same reason as cashOuts.
    var patchSkips: [Date]?
    // The user's own list of patch sites, in rotation order; nil means the default list. Optional for the same reason as cashOuts.
    var patchSites: [String]?
    // The day the user said they were done with patches, and the last time they put the question off. Optional like cashOuts.
    var patchPlanEndedOn: Date?
    var patchEndAskedOn: Date?
    // Set from Plan to keep the lozenges on Today after they would otherwise be hidden.
    var keepTablets: Bool?
    // The end of the journey: when the user stopped, whether they chose the light mode, and when they last put it off. Optional like cashOuts.
    var journeyEndedOn: Date?
    var journeyAskedOn: Date?
    var lightModeOn: Bool?
    // Landmark ids the user has acknowledged. Optional for the same reason as cashOuts.
    var celebrated: [String]?
    // The weekly check-in answers. Optional for the same reason as cashOuts.
    var checkIns: [CheckIn]?
}

extension AppState {
    var lastCig: Date { ([quitDate] + slips.map(\.date)).max()! }
    var tabletsToday: [Date] { tablets.filter(Calendar.current.isDateInToday) }
    var patchToday: PatchLog? { patches.last { Calendar.current.isDateInToday($0.date) } }
    var sites: [String] { patchSites ?? defaultSites }

    // Logged patches keep the site name they were stored with, so editing the list never rewrites history.
    // The rotation follows the last patch; if that site is no longer in the list, it goes to the site unused for the longest
    // (never used first), which keeps rotating instead of restarting at the top.
    var nextSite: String {
        let list = sites
        guard !list.isEmpty else { return "" }
        if let last = patches.last?.site, let i = list.firstIndex(of: last) { return list[(i + 1) % list.count] }
        guard !patches.isEmpty else { return list[0] }
        func lastUse(_ site: String) -> Date { patches.last { $0.site == site }?.date ?? .distantPast }
        return list.min { lastUse($0) < lastUse($1) } ?? list[0]
    }

    static func cleanSite(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    func canAddSite(_ name: String) -> Bool {
        let n = Self.cleanSite(name)
        return !n.isEmpty && n.count <= 40 && !sites.contains { $0.compare(n, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
    }

    @discardableResult
    mutating func addSite(_ name: String) -> Bool {
        guard canAddSite(name) else { return false }
        patchSites = sites + [Self.cleanSite(name)]
        return true
    }

    // At least one site always stays, since a patch needs somewhere to go.
    mutating func removeSites(_ names: Set<String>) {
        let kept = sites.filter { !names.contains($0) }
        guard !kept.isEmpty else { return }
        patchSites = kept
    }

    mutating func moveSites(from offsets: IndexSet, to destination: Int) {
        // Same result as SwiftUI's move(fromOffsets:toOffset:), kept here so the widget target need not import SwiftUI.
        let list = sites
        let moved = offsets.sorted().filter { list.indices.contains($0) }.map { list[$0] }
        var rest: [String] = []
        var insertAt = 0
        for (i, name) in list.enumerated() where !offsets.contains(i) {
            if i < destination { insertAt = rest.count + 1 }
            rest.append(name)
        }
        rest.insert(contentsOf: moved, at: min(insertAt, rest.count))
        patchSites = rest
    }

    mutating func resetSites() { patchSites = nil }

    func patchSkipped(on day: Date, calendar cal: Calendar = .current) -> Bool {
        (patchSkips ?? []).contains { cal.isDate($0, inSameDayAs: day) }
    }

    var lightMode: Bool { lightModeOn == true }

    var patchEnded: Bool { patchPlanEndedOn != nil }

    // After five days without a patch the app asks once whether the user is done, and again a week after "Plus tard".
    func patchEndSuggested(_ now: Date) -> Bool {
        // Five days without a patch, or a plan that has run out and no patch put on today.
        let finished = stepInfo(plan: plan, start: quitDate, now: now) == nil && patchFreeDays(now) >= 1
        guard !patchEnded, patchFreeDays(now) >= 5 || finished else { return false }
        return patchEndAskedOn.map { now.timeIntervalSince($0) >= 7 * 86400 } ?? true
    }

    // Once the patches are over and no lozenge was taken for two weeks, the lozenge section leaves Today.
    // The journal keeps the history, and Plan can bring the section back.
    func tabletsVisible(_ now: Date) -> Bool {
        guard let ended = patchPlanEndedOn, keepTablets != true else { return true }
        return now.timeIntervalSince(max(ended, tablets.max() ?? .distantPast)) < 14 * 86400
    }

    mutating func endPatchPlan(_ now: Date) { if !patchEnded { patchPlanEndedOn = now } }
    mutating func postponePatchEnd(_ now: Date) { patchEndAskedOn = now }

    var patchSkippedToday: Bool { patchSkipped(on: .now) }

    // A patch worn more than a day is tired, unless the user has said since then that they went without one:
    // on a day off, and the day after, there is no old patch left to change.
    func patchMood(_ now: Date, calendar cal: Calendar = .current) -> PatchMood {
        if patchEnded && patches.last.map({ !cal.isDate($0.date, inSameDayAs: now) }) ?? true { return .sleeping }
        let today = patches.last { cal.isDate($0.date, inSameDayAs: now) }
        if let last = patches.last, now.timeIntervalSince(last.date) > 86400,
           !patchSkipped(on: now, calendar: cal), !(patchSkips ?? []).contains(where: { $0 > last.date }) {
            return .tired
        }
        return today != nil ? .flying : .sleeping
    }

    // Skipping only stands for a day without a patch, so it is refused once one is logged that day.
    mutating func skipPatch(_ now: Date, calendar cal: Calendar = .current) {
        guard !patchSkipped(on: now, calendar: cal), !patches.contains(where: { cal.isDate($0.date, inSameDayAs: now) }) else { return }
        patchSkips = (patchSkips ?? []) + [now]
    }

    mutating func unskipPatch(_ day: Date, calendar cal: Calendar = .current) {
        patchSkips?.removeAll { cal.isDate($0, inSameDayAs: day) }
    }

    // Logging a patch on a day marked without one means the user changed their mind.
    mutating func logPatch(_ log: PatchLog, calendar cal: Calendar = .current) {
        unskipPatch(log.date, calendar: cal)
        patchPlanEndedOn = nil
        patches.append(log)
    }

    // One reminder per day at patch time, from `now` on, leaving out the days marked without a patch.
    func patchReminderDates(from now: Date, days: Int, calendar cal: Calendar = .current) -> [Date] {
        guard !patchEnded else { return [] }
        return (0..<max(0, days)).compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)),
                  let at = cal.date(bySettingHour: patchHour, minute: patchMinute, second: 0, of: day),
                  at > now, !patchSkipped(on: day, calendar: cal) else { return nil }
            return at
        }
    }

    func avoided(_ now: Date) -> Int {
        max(0, Int(now.timeIntervalSince(quitDate) / 86400 * Double(cigsPerDay)) - slips.count)
    }

    func saved(_ now: Date) -> Double {
        Double(avoided(now)) * weeklySpend / Double(cigsPerDay * 7)
    }

    var cashedOut: Double { (cashOuts ?? []).reduce(0) { $0 + $1.amount } }

    // Clamped because `saved` can drop below what was already taken out (slip, edited price or quit date).
    // Floored so the screen never offers a cent that is not there yet.
    func piggy(_ now: Date) -> Double {
        max(0, ((saved(now) - cashedOut) * 100 + 1e-6).rounded(.down) / 100)
    }

    func cashOutAmount(_ text: String, now: Date) -> Double? {
        guard let value = Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")) else { return nil }
        let amount = (value * 100).rounded() / 100
        return amount > 0 && amount <= piggy(now) ? amount : nil
    }
}

struct JournalStats: Equatable {
    var lastWeek: Int
    var weekBefore: Int
    var overcomePercent: Int?
    var smokeFreeDays: Int
    var cashedOut: Double
    var perDay: [Int]
}

extension AppState {
    // A craving counts as overcome when no cigarette followed it within the hour.
    func journalStats(_ now: Date, calendar cal: Calendar = .current) -> JournalStats {
        let week: TimeInterval = 7 * 86400
        let past = cravings.filter { $0.date <= now }
        let overcome = past.filter { c in !slips.contains { $0.date >= c.date && $0.date.timeIntervalSince(c.date) <= 3600 } }.count
        let today = cal.startOfDay(for: now)
        let perDay = (0..<7).reversed().map { back in
            let day = cal.date(byAdding: .day, value: -back, to: today)!
            return past.filter { cal.isDate($0.date, inSameDayAs: day) }.count
        }
        return JournalStats(
            lastWeek: past.filter { now.timeIntervalSince($0.date) < week }.count,
            weekBefore: past.filter { (week..<2 * week).contains(now.timeIntervalSince($0.date)) }.count,
            overcomePercent: past.isEmpty ? nil : Int((Double(overcome) / Double(past.count) * 100).rounded()),
            smokeFreeDays: max(0, Int(now.timeIntervalSince(lastCig) / 86400)),
            cashedOut: cashedOut,
            perDay: perDay
        )
    }
}

func defaultPlan(startingAt mg: Int) -> [PatchStep] {
    [21, 14, 7].filter { $0 <= mg }.map { PatchStep(mg: $0, days: 28) }
}

struct StepInfo: Equatable {
    let index: Int
    let mg: Int
    let day: Int
    let days: Int
    let left: Int
    let next: Int?
}

func stepInfo(plan: [PatchStep], start: Date, now: Date, calendar cal: Calendar = .current) -> StepInfo? {
    let d = cal.dateComponents([.day], from: cal.startOfDay(for: start), to: cal.startOfDay(for: now)).day ?? 0
    var acc = 0
    for (i, p) in plan.enumerated() {
        if d < acc + p.days {
            return StepInfo(index: i, mg: p.mg, day: d - acc + 1, days: p.days, left: acc + p.days - d, next: i + 1 < plan.count ? plan[i + 1].mg : nil)
        }
        acc += p.days
    }
    return nil
}

let milestones: [(TimeInterval, String)] = [
    (20 * 60, "Pouls et tension reviennent à la normale"),
    (24 * 3600, "Le monoxyde de carbone a quitté le sang"),
    (48 * 3600, "Goût et odorat s'améliorent"),
    (72 * 3600, "Respirer devient plus facile"),
    (14 * 86400, "La circulation s'améliore"),
    (90 * 86400, "Toux et essoufflement diminuent"),
    (365 * 86400, "Risque d'infarctus divisé par 2 environ"),
]

let triggers = ["Café", "Après repas", "Stress", "Alcool", "Ennui", "Social", "Pause", "Conduite"]
let intensityLabels = ["Légère", "Présente", "Bien là", "Forte", "Très forte"]
let triggerIcons = ["Café": "cup.and.saucer", "Après repas": "fork.knife", "Stress": "bolt", "Alcool": "wineglass", "Ennui": "hourglass", "Social": "person.2", "Pause": "pause.circle", "Conduite": "car"]
let defaultSites = ["Bras gauche", "Bras droit", "Hanche gauche", "Hanche droite", "Dos gauche", "Dos droit"]

func euroAmount(_ v: Double) -> String { String(format: "%.2f", v).replacingOccurrences(of: ".", with: ",") }
func euros(_ v: Double) -> String { euroAmount(v) + "\u{00A0}€" }

func duration(_ t: TimeInterval) -> String {
    let m = max(0, Int(t / 60)), d = m / 1440, h = m % 1440 / 60
    return d > 0 ? "\(d) j \(h) h" : h > 0 ? "\(h) h \(m % 60) min" : "\(m) min"
}
