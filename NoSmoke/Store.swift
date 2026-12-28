import Foundation
import UserNotifications

final class Store: ObservableObject {
    @Published var s: AppState { didSet { Persistence.save(s) } }
    @Published var tab = 0
    // Not saved: the closing screen of the journey, and whether the data was erased on it.
    @Published var farewell = false
    @Published var erased = false

    init() {
        s = Persistence.load()
        if ![Persistence.url, Persistence.mirror].allSatisfy({ FileManager.default.fileExists(atPath: $0.path) }) { Persistence.save(s) }
        tab = UserDefaults.standard.integer(forKey: "tab")
    }

    func reload() { s = Persistence.load() }

    // Erases everything the app holds, for the end of the journey: the state in the app and the widget's group,
    // the pending reminders, and the saved tab. The app is then back to a first launch.
    func eraseEverything() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        for u in [Persistence.url, Persistence.mirror] { try? FileManager.default.removeItem(at: u) }
        UserDefaults.standard.removeObject(forKey: "tab")
        s = AppState()
        tab = 0
        erased = true
        farewell = true
    }

    func summary() -> String {
        let cal = Calendar.current
        let lines = (0..<14).compactMap { i -> String? in
            guard let day = cal.date(byAdding: .day, value: -i, to: .now), day >= cal.startOfDay(for: s.quitDate) else { return nil }
            let on = { (d: Date) in cal.isDate(d, inSameDayAs: day) }
            let patch = s.patchSkipped(on: day, calendar: cal) ? ", pas de patch" : ""
            return "\(day.formatted(date: .abbreviated, time: .omitted)) : \(s.tablets.filter(on).count) comprimés, \(s.cravings.filter { on($0.date) }.count) envies, \(s.slips.filter { on($0.date) }.count) cigarettes\(patch)"
        }
        let plan = s.plan.map { "\($0.mg) mg × \($0.days) j" }.joined(separator: " ; ")
        return "Arrêt du tabac depuis le \(s.quitDate.formatted(date: .long, time: .omitted)). Plan de patch : \(plan).\n" + lines.joined(separator: "\n")
    }
}

enum Reminders {
    static func refresh(_ s: AppState) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            center.removeAllPendingNotificationRequests()
            guard s.remindersAllowed else { return }
            let cal = Calendar.current
            var acc = 0
            for (i, p) in s.plan.enumerated() {
                if i > 0, s.patchRemindersAllowed, let day = cal.date(byAdding: .day, value: acc, to: cal.startOfDay(for: s.quitDate)),
                   let at = cal.date(bySettingHour: 9, minute: 0, second: 0, of: day), at > .now {
                    add(center, "palier\(i)", "Nouveau palier", "À partir d'aujourd'hui : patch \(p.mg) mg.",
                        UNCalendarNotificationTrigger(dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: at), repeats: false))
                }
                acc += p.days
            }
            // One dated reminder per day instead of a repeating one, so a day marked without a patch can be left out.
            // iOS keeps at most 64 pending requests; the app tops this up every time it comes to the foreground.
            let paliers = max(0, s.plan.count - 1)
            for at in s.patchReminderDates(from: .now, days: min(30, 64 - paliers), calendar: cal) {
                let c = cal.dateComponents([.year, .month, .day], from: at)
                add(center, "patch-\(c.year!)-\(c.month!)-\(c.day!)", "Changer le patch", "Retire l'ancien et pose le nouveau sur une peau propre et sèche, ailleurs qu'hier.",
                    UNCalendarNotificationTrigger(dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: at), repeats: false))
            }
            // A weekly nudge, Sunday at 18:00: the answer is given on Today, where a card asks the question.
            var weekly = DateComponents()
            weekly.weekday = 1
            weekly.hour = 18
            add(center, "weekly-checkin", "Un petit bilan\u{202F}?", "C'était bien cette semaine\u{202F}? Deux secondes pour le dire.",
                UNCalendarNotificationTrigger(dateMatching: weekly, repeats: true))
        }
    }

    // -screenshots keeps the notification prompt, which simctl cannot answer, off the captures.
    static func refreshIfAllowed(_ s: AppState) {
        guard s.onboarded == true, !UserDefaults.standard.bool(forKey: "screenshots") else { return }
        refresh(s)
    }

    private static func add(_ c: UNUserNotificationCenter, _ id: String, _ title: String, _ body: String, _ trigger: UNNotificationTrigger) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        c.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
