import SwiftUI

struct JournalView: View {
    @EnvironmentObject var store: Store

    private struct Row: Identifiable { let id = UUID(); let date: Date; let muted: Bool; let label: String }

    private var rows: [Row] {
        let s = store.s
        let cravings: [Row] = s.cravings.map { Row(date: $0.date, muted: false, label: intensityLabels[$0.intensity - 1] + ($0.trigger.isEmpty ? "" : " · \($0.trigger)")) }
        let slips: [Row] = s.slips.map { Row(date: $0.date, muted: true, label: "Cigarette fumée" + ($0.trigger.isEmpty ? "" : " · \($0.trigger)")) }
        let cashOuts: [Row] = (s.cashOuts ?? []).map { Row(date: $0.date, muted: false, label: "\(euros($0.amount)) sortis de la tirelire" + ($0.note.isEmpty ? "" : " · \($0.note)")) }
        let patches: [Row] = s.patches.map { Row(date: $0.date, muted: true, label: "Patch posé · \($0.site.lowercased())") }
        let skips: [Row] = (s.patchSkips ?? []).map { Row(date: $0, muted: false, label: "Journée sans patch · ça se fête") }
        let checkIns: [Row] = (s.checkIns ?? []).map { Row(date: $0.date, muted: false, label: "Bilan de la semaine · " + checkInMoods[min($0.mood, checkInMoods.count - 1)].lowercased()) }
        return (cravings + slips + cashOuts + patches + skips + checkIns).sorted { $0.date > $1.date }
    }

    private var days: [(day: Date, rows: [Row])] {
        let cal = Calendar.current
        var out: [(day: Date, rows: [Row])] = []
        for r in rows.prefix(100) {
            let d = cal.startOfDay(for: r.date)
            if out.last?.day == d { out[out.count - 1].rows.append(r) } else { out.append((d, [r])) }
        }
        return out
    }

    var body: some View {
        let st = store.s.journalStats(.now)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Journal").font(Jardin.serif(34)).foregroundStyle(Jardin.ink).padding(.top, 6)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    tile("Envies · 7 jours", "\(st.lastWeek)", delta: st.lastWeek - st.weekBefore)
                    tile("Traversées", st.overcomePercent.map { "\($0)\u{202F}%" } ?? "–")
                    tile("Sans cigarette", "\(st.smokeFreeDays)\u{00A0}j")
                    tile("Sorti de la tirelire", euros(st.cashedOut))
                }
                .padding(.top, 16)
                WeekBars(counts: st.perDay).padding(.top, 18)
                if days.isEmpty {
                    Text("Rien pour l'instant.").font(Jardin.sans(14)).foregroundStyle(Jardin.muted).padding(.top, 24)
                }
                ForEach(days, id: \.day) { d in
                    Text(dayTitle(d.day)).font(Jardin.sans(13, weight: .semibold)).foregroundStyle(Jardin.muted).padding(.top, 22)
                    ForEach(d.rows) { r in
                        HStack(spacing: 10) {
                            Text(r.label).foregroundStyle(r.muted ? Jardin.muted : Jardin.ink)
                            Spacer()
                            Text(r.date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute())).foregroundStyle(Jardin.muted)
                        }
                        .font(Jardin.sans(14)).padding(.vertical, 11).hairline()
                    }
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 32)
        }
        .screenBackground()
    }

    private func dayTitle(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return "Aujourd'hui" }
        if cal.isDateInYesterday(d) { return "Hier" }
        let s = d.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "fr_FR")))
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    private func tile(_ label: String, _ value: String, delta: Int? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(Jardin.sans(12)).foregroundStyle(Jardin.muted)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value).font(Jardin.serif(24)).foregroundStyle(Jardin.ink)
                if let delta, delta != 0 {
                    Text(delta < 0 ? "↓\u{00A0}\(-delta)" : "↑\u{00A0}\(delta)").font(Jardin.sans(12, weight: .semibold))
                        .foregroundStyle(delta < 0 ? Jardin.terra : Jardin.muted)
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Jardin.paper, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Jardin.line))
    }
}

private struct WeekBars: View {
    let counts: [Int]

    var body: some View {
        let peak = max(counts.max() ?? 0, 1)
        let cal = Calendar.current
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(counts.indices, id: \.self) { i in
                let day = cal.date(byAdding: .day, value: i - 6, to: .now)!
                VStack(spacing: 6) {
                    Text(counts[i] > 0 ? "\(counts[i])" : "").font(Jardin.sans(11)).foregroundStyle(Jardin.muted)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(counts[i] == 0 ? Jardin.line : i == 6 ? Jardin.terra : Jardin.ink)
                        .frame(width: 12, height: counts[i] == 0 ? 3 : 8 + 40 * CGFloat(counts[i]) / CGFloat(peak))
                    Text(day.formatted(.dateTime.weekday(.narrow).locale(Locale(identifier: "fr_FR"))).uppercased())
                        .font(Jardin.sans(11)).foregroundStyle(i == 6 ? Jardin.terra : Jardin.muted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 84, alignment: .bottom)
        .accessibilityElement()
        .accessibilityLabel("Envies des 7 derniers jours\u{00A0}: \(counts.map(String.init).joined(separator: ", "))")
    }
}
