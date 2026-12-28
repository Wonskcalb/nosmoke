import Foundation

// Symbolic landmarks. Pure logic, so it can be tested without a view.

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
        case .patchFree: return "Libre de nicotine depuis \(value) jours"
        case .saved: return "\(value)\u{00A0}€ gardés"
        }
    }

    // Each landmark has its own line; the default only guards against a landmark added without one.
    var message: String {
        switch (kind, value) {
        case (.smokeFree, 7): return "Une semaine entière. Le plus dur du début est derrière toi."
        case (.smokeFree, 14): return "Deux semaines. Ton corps respire déjà autrement."
        case (.smokeFree, 30): return "Un mois. Ce n'est plus un essai, c'est un changement."
        case (.smokeFree, 60): return "Deux mois, et la cigarette prend de moins en moins de place."
        case (.smokeFree, 100): return "Plus de cent jours. Tu peux être fier de la route faite."
        case (.smokeFree, 180): return "Six mois. Tu as tenu à travers bien des journées ordinaires."
        case (.smokeFree, 365): return "Une année entière. Prends un moment pour ça."
        case (.patchFree, 3): return "Trois jours sans nicotine, et tu tiens bien. Bravo."
        case (.patchFree, 7): return "Une semaine sans nicotine. Ton corps n'en a plus besoin pour avancer."
        case (.patchFree, 14): return "Deux semaines sans nicotine. C'est une vraie étape."
        case (.patchFree, 30): return "Un mois sans nicotine. Super Patch peut dormir tranquille."
        case (.saved, 20): return "De quoi te payer un bon café-croissant, ou deux."
        case (.saved, 50): return "De quoi te faire un petit plaisir. La tirelire t'attend."
        case (.saved, 100): return "Cent euros qui ne sont pas partis en fumée."
        case (.saved, 250): return "Un joli pécule. Qu'est-ce que tu t'offrirais avec ?"
        case (.saved, 500): return "Un week-end, peut-être. C'est toi qui décides."
        case (.saved, 1000): return "Mille euros. Voilà ce que ça donne, jour après jour."
        default: return "Une étape de plus, et elle est bien à toi."
        }
    }
}

let smokeFreeLandmarks = [7, 14, 30, 60, 100, 180, 365]
let patchFreeLandmarks = [3, 7, 14, 30]
let savedLandmarks = [20, 50, 100, 250, 500, 1000]

extension AppState {
    func smokeFreeDays(_ now: Date) -> Int { max(0, Int(now.timeIntervalSince(lastCig) / 86400)) }

    // Whole days since the last patch was put on, or since the quit date if none was ever logged.
    func patchFreeDays(_ now: Date) -> Int {
        max(0, Int(now.timeIntervalSince(patches.map(\.date).max() ?? quitDate) / 86400))
    }

    // Patches and lozenges both count: "nicotine-free" would be untrue after a lozenge.
    func nicotineFreeDays(_ now: Date) -> Int {
        max(0, Int(now.timeIntervalSince((patches.map(\.date) + tablets + [quitDate]).max()!) / 86400))
    }

    func reachedMilestones(_ now: Date) -> [Milestone] {
        smokeFreeLandmarks.filter { $0 <= smokeFreeDays(now) }.map { Milestone(kind: .smokeFree, value: $0) }
            + patchFreeLandmarks.filter { $0 <= nicotineFreeDays(now) }.map { Milestone(kind: .patchFree, value: $0) }
            + savedLandmarks.filter { Double($0) <= saved(now) }.map { Milestone(kind: .saved, value: $0) }
    }

    // One landmark at a time: the highest not yet acknowledged of each kind, smoke-free first.
    func pendingMilestone(_ now: Date) -> Milestone? {
        guard !lightMode, !journeyEnded else { return nil }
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
}
