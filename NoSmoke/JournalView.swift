import SwiftUI

struct JournalView: View {
    @EnvironmentObject var store: Store

    private struct Row: Identifiable { let id = UUID(); let date: Date; let muted: Bool; let label: String }

    private var rows: [Row] {
        (store.s.cravings.map { Row(date: $0.date, muted: false, label: intensityLabels[$0.intensity - 1] + ($0.trigger.isEmpty ? "" : " · \($0.trigger)")) }
         + store.s.slips.map { Row(date: $0.date, muted: true, label: "Cigarette fumée" + ($0.trigger.isEmpty ? "" : " · \($0.trigger)")) }
         + (store.s.cashOuts ?? []).map { Row(date: $0.date, muted: false, label: "\(euros($0.amount)) sortis de la tirelire" + ($0.note.isEmpty ? "" : " · \($0.note)")) })
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Journal").font(Jardin.serif(34)).foregroundStyle(Jardin.ink).padding(.top, 6)
                Text("Tes envies, tes écarts et ce que tu as sorti de la tirelire.")
                    .font(Jardin.sans(15)).foregroundStyle(Jardin.muted).padding(.top, 8).padding(.bottom, 12)
                if rows.isEmpty {
                    Text("Rien pour l'instant.").font(Jardin.sans(14)).foregroundStyle(Jardin.muted).padding(.top, 8)
                }
                ForEach(rows.prefix(100)) { r in
                    HStack(spacing: 10) {
                        Text(r.label).foregroundStyle(r.muted ? Jardin.muted : Jardin.ink)
                        Spacer()
                        Text(r.date.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(Jardin.muted)
                    }
                    .font(Jardin.sans(14)).padding(.vertical, 12).hairline()
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 32)
        }
        .screenBackground()
    }
}
