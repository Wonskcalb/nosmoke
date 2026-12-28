import Foundation

// The end of the journey: the app is meant to be left behind one day.
// After a year without smoking it offers to wind down, either in a light mode or by stopping altogether.

extension AppState {
    var journeyEnded: Bool { journeyEndedOn != nil }

    // Offered at one smoke-free year, and again a month after "Plus tard".
    func journeyEndSuggested(_ now: Date) -> Bool {
        guard !journeyEnded, !lightMode, smokeFreeDays(now) >= 365 else { return false }
        return journeyAskedOn.map { now.timeIntervalSince($0) >= 30 * 86400 } ?? true
    }

    // Light mode: no patch or step reminder, no landmark cards; the Sunday check-in stays.
    mutating func chooseLightMode(_ now: Date) {
        endPatchPlan(now)
        lightModeOn = true
        journeyAskedOn = now
    }

    mutating func postponeJourneyEnd(_ now: Date) { journeyAskedOn = now }

    // "J'arrête ici": every reminder goes, the journal stays readable.
    mutating func endJourney(_ now: Date) {
        endPatchPlan(now)
        journeyEndedOn = now
    }

    // Reminders left to schedule once the user is winding down.
    var remindersAllowed: Bool { !journeyEnded }
    var patchRemindersAllowed: Bool { !journeyEnded && !lightMode && !patchEnded }
}

struct JourneyRecap: Equatable {
    var smokeFreeDays: Int
    var saved: Double
    var cravings: Int
    var goodWeeks: Int
}

extension AppState {
    func journeyRecap(_ now: Date) -> JourneyRecap {
        JourneyRecap(
            smokeFreeDays: smokeFreeDays(now),
            saved: saved(now),
            cravings: cravings.filter { $0.date <= now }.count,
            goodWeeks: (checkIns ?? []).filter { $0.mood == 0 }.count
        )
    }
}
