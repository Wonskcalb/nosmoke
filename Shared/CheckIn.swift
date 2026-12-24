import Foundation

// The weekly "was it a good week?" question. Pure logic, so it can be tested without a view.

struct CheckIn: Codable, Identifiable {
    var id = UUID()
    var date: Date
    // Index into checkInMoods: 0 good, 1 so-so, 2 hard.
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
    // Due a week after the last answer, or after the quit date for the first one.
    func checkInDue(_ now: Date) -> Bool {
        now.timeIntervalSince((checkIns ?? []).map(\.date).max() ?? quitDate) >= 7 * 86400
    }

    mutating func answerCheckIn(_ mood: Int, _ now: Date) {
        guard checkInDue(now), checkInMoods.indices.contains(mood) else { return }
        checkIns = (checkIns ?? []) + [CheckIn(date: now, mood: mood)]
    }

    func weekRecap(_ now: Date) -> String {
        let n = cravings.filter { $0.date <= now && now.timeIntervalSince($0.date) < 7 * 86400 }.count
        let kept = max(0, saved(now) - saved(now.addingTimeInterval(-7 * 86400)))
        let cravingsText = n == 0 ? "aucune envie notée" : "\(n) envie\(n > 1 ? "s" : "") traversée\(n > 1 ? "s" : "")"
        return "Cette semaine : \(cravingsText), \(euros(kept)) gardés."
    }
}
