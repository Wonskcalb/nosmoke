import Foundation

// Symbolic landmarks and the weekly check-in. Pure logic, so it can be tested without a view.

enum MilestoneKind: String, CaseIterable {
    case smokeFree, patchFree, saved
}

struct Milestone: Equatable, Identifiable {
    let kind: MilestoneKind
    let value: Int
    var id: String { "\(kind.rawValue)-\(value)" }

    var title: String {
        switch kind {
        case .smokeFree: return "\(value) jours sans fumer"
        case .patchFree: return "\(value) jours sans patch"
        case .saved: return "\(value)\u{00A0}€ gardés"
        }
    }

    var message: String {
        switch kind {
        case .smokeFree:
            switch value {
            case ..<10: return "Une semaine entière. Le plus dur du début est derrière toi."
            case ..<20: return "Deux semaines. Ton corps respire déjà autrement."
            case ..<40: return "Un mois. Ce n'est plus un essai, c'est un changement."
            case ..<100: return "Deux mois, et la cigarette prend de moins en moins de place."
            case ..<200: return "Plus de cent jours. Tu peux être fier de la route faite."
            case ..<365: return "Six mois. Tu as tenu à travers bien des journées ordinaires."
            default: return "Une année entière. Prends un moment pour ça."
            }
        case .patchFree:
            switch value {
            case ..<5: return "Trois jours sans patch, et tu tiens bien. Bravo."
            case ..<10: return "Une semaine sans patch. Ton corps n'en a plus besoin pour avancer."
            case ..<20: return "Deux semaines sans patch. C'est une vraie étape."
            default: return "Un mois sans patch. Super Patch peut dormir tranquille."
            }
        case .saved:
            switch value {
            case ..<30: return "De quoi te payer un bon café-croissant, ou deux."
            case ..<75: return "De quoi te faire un petit plaisir. La tirelire t'attend."
            case ..<150: return "Cent euros qui ne sont pas partis en fumée."
            case ..<400: return "Un joli pécule. Qu'est-ce que tu t'offrirais avec ?"
            case ..<800: return "Un week-end, peut-être. C'est toi qui décides."
            default: return "Mille euros. Voilà ce que ça donne, jour après jour."
            }
        }
    }
}

let smokeFreeLandmarks = [7, 14, 30, 60, 100, 180, 365]
let patchFreeLandmarks = [3, 7, 14, 30]
let savedLandmarks = [20, 50, 100, 250, 500, 1000]

struct CheckIn: Codable, Identifiable {
    var id = UUID()
    var date: Date
    // 0 good, 1 so-so, 2 hard
    var mood: Int
}

let checkInMoods = ["Plutôt bien", "Comme ci, comme ça", "Pas facile"]

func checkInReply(_ mood: Int) -> String {
    switch mood {
    case 0: return "Content de l'entendre. Continue comme ça, à ton rythme."
    case 1: return "Une semaine en demi-teinte, ça arrive. Tu es toujours là, c'est l'essentiel."
    default: return "Merci de l'avoir dit. Les semaines difficiles comptent aussi. Si une envie monte, l'onglet Envies est là."
    }
}

extension AppState {
    func smokeFreeDays(_ now: Date) -> Int { max(0, Int(now.timeIntervalSince(lastCig) / 86400)) }

    // Whole days since the last patch was put on, or since the quit date if none was ever logged.
    func patchFreeDays(_ now: Date) -> Int {
        max(0, Int(now.timeIntervalSince(patches.map(\.date).max() ?? quitDate) / 86400))
    }

    func reachedMilestones(_ now: Date) -> [Milestone] {
        smokeFreeLandmarks.filter { $0 <= smokeFreeDays(now) }.map { Milestone(kind: .smokeFree, value: $0) }
            + patchFreeLandmarks.filter { $0 <= patchFreeDays(now) }.map { Milestone(kind: .patchFree, value: $0) }
            + savedLandmarks.filter { Double($0) <= saved(now) }.map { Milestone(kind: .saved, value: $0) }
    }

    // One landmark at a time: the highest not yet acknowledged of each kind, smoke-free first.
    func pendingMilestone(_ now: Date) -> Milestone? {
        let seen = Set(celebrated ?? [])
        let open = reachedMilestones(now).filter { !seen.contains($0.id) }
        for kind in MilestoneKind.allCases {
            if let m = open.filter({ $0.kind == kind }).max(by: { $0.value < $1.value }) { return m }
        }
        return nil
    }

    // Acknowledging a landmark also retires the lower ones of the same kind, so they never pile up.
    mutating func celebrate(_ m: Milestone, _ now: Date) {
        let lower = reachedMilestones(now).filter { $0.kind == m.kind && $0.value <= m.value }
        celebrated = Array(Set((celebrated ?? []) + lower.map(\.id) + [m.id])).sorted()
    }

    // The check-in is due a week after the last one, or after the quit date for the first.
    func checkInDue(_ now: Date) -> Bool {
        now.timeIntervalSince((checkIns ?? []).map(\.date).max() ?? quitDate) >= 7 * 86400
    }

    mutating func answerCheckIn(_ mood: Int, _ now: Date) {
        guard checkInDue(now), checkInMoods.indices.contains(mood) else { return }
        checkIns = (checkIns ?? []) + [CheckIn(date: now, mood: mood)]
    }

    // What the week looked like, shown above the question.
    func weekRecap(_ now: Date) -> String {
        let n = cravings.filter { now.timeIntervalSince($0.date) < 7 * 86400 && $0.date <= now }.count
        let kept = max(0, saved(now) - saved(now.addingTimeInterval(-7 * 86400)))
        let cravingsText = n == 0 ? "aucune envie notée" : "\(n) envie\(n > 1 ? "s" : "") traversée\(n > 1 ? "s" : "")"
        return "Cette semaine : \(cravingsText), \(euros(kept)) gardés."
    }
}
