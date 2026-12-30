import SwiftUI
import Combine

struct EnviesView: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var noting = false
    @State private var confirmation = ""
    @State private var running = false
    @State private var finished = false
    @State private var started = Date()
    @State private var left = 600
    @State private var level = 3
    @State private var shrink = 1.0
    @State private var phase = "Inspire 4 s · expire 6 s"

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let ideas: [(String, String)] = [
        ("drop", "Un verre d'eau"), ("figure.walk", "Marcher"),
        ("mouth", "Les dents"), ("hand.raised", "Les mains"),
    ]

    private var recent: Craving? {
        guard let c = store.s.cravings.last, Date.now.timeIntervalSince(c.date) < 1800 else { return nil }
        return c
    }

    private var subtitle: String {
        guard let c = recent else { return "Une envie passe en quelques minutes. On la laisse passer ensemble." }
        let hm = c.date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        return "Une envie \(intensityLabels[min(max(c.intensity - 1, 0), 4)].lowercased()), notée à \(hm). On la laisse passer ensemble."
    }

    private var topTrigger: String? {
        Dictionary(grouping: store.s.cravings.map(\.trigger).filter { !$0.isEmpty }, by: { $0 })
            .mapValues(\.count).max { $0.value < $1.value }?.key
    }

    private var hourCounts: [Int] {
        var h = [Int](repeating: 0, count: 24)
        for c in store.s.cravings { h[Calendar.current.component(.hour, from: c.date)] += 1 }
        return h
    }

    private static let phrases = [
        "Café": "après le café", "Après repas": "après le repas", "Stress": "quand tu es sous tension",
        "Alcool": "avec un verre", "Ennui": "quand tu t'ennuies", "Social": "entre amis",
        "Pause": "pendant les pauses", "Conduite": "au volant",
    ]

    private var insight: String {
        guard store.s.cravings.count >= 2, let t = topTrigger else {
            return "Après quelques envies notées, tu verras ici ce qui les déclenche et l'heure où elles arrivent le plus."
        }
        return "Tes envies arrivent surtout \(Self.phrases[t] ?? "autour de « \(t) »")."
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Envies").font(Jardin.serif(34)).padding(.top, 6)
                noteRow.padding(.top, 14)
                if !confirmation.isEmpty {
                    Text(confirmation).font(Jardin.sans(14)).foregroundStyle(Jardin.muted).padding(.top, 8)
                }
                Text(subtitle).font(Jardin.sans(15)).foregroundStyle(Jardin.muted).lineSpacing(3).padding(.top, 18)
                breath.frame(maxWidth: .infinity).padding(.top, 14)
                Text(String(format: "%02d:%02d", left / 60, left % 60))
                    .font(Jardin.serif(44)).monospacedDigit()
                    .frame(maxWidth: .infinity).padding(.top, 8)
                Text(phase).font(Jardin.sans(14)).foregroundStyle(Jardin.muted)
                    .frame(maxWidth: .infinity).padding(.top, 4)
                Button(running ? "J'ai fini" : "Lancer 10 minutes") { running ? stop() : start() }
                    .buttonStyle(PrimaryButtonStyle())
                    .frame(maxWidth: .infinity).padding(.top, 14)
                HStack(alignment: .top, spacing: 0) {
                    ForEach(ideas, id: \.0) { idea in
                        VStack(spacing: 6) {
                            Image(systemName: idea.0).font(.system(size: 18)).frame(height: 22)
                            Text(idea.1).font(Jardin.sans(12)).foregroundStyle(Jardin.muted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 22)
                if store.s.tabletsVisible(.now) {
                    Button("Prendre un comprimé") { store.s.tablets.append(.now); store.tab = 0 }
                        .font(Jardin.sans(14, weight: .medium)).foregroundStyle(Jardin.terra)
                        .frame(maxWidth: .infinity).padding(.top, 14)
                }
                Rectangle().fill(Jardin.line).frame(height: 1).padding(.vertical, 24)
                Text("Ce que tu apprends").font(Jardin.serif(20)).foregroundStyle(Jardin.ink)
                HourChart(counts: hourCounts).padding(.top, 14)
                Text(insight).font(Jardin.sans(15)).foregroundStyle(store.s.cravings.count < 2 ? Jardin.muted : Jardin.ink).padding(.top, 10)
            }
            .padding(.horizontal, 24).padding(.bottom, 32)
        }
        .screenBackground()
        .sensoryFeedback(.success, trigger: store.s.cravings.count + store.s.slips.count)
        .sheet(isPresented: $noting) {
            CravingSheet { intensity in
                if !running { level = intensity - 1 }
                confirmation = "Envie notée. Elle va passer."
            } slipped: {
                confirmation = "C'est noté. On repart, le compteur continue avec toi."
            }
        }
        .onAppear { level = recent.map { min(max($0.intensity - 1, 0), 4) } ?? 3 }
        .onReceive(tick) { _ in
            guard running else { return }
            left -= 1
            let t = 600 - left
            phase = t % 10 < 4 ? "Inspire…" : "Expire…"
            if t % 10 == 0 {
                withAnimation(.easeInOut(duration: 0.6)) { shrink = max(0.45, shrink * 0.85) }
                if level > 0 { level -= 1 }
            }
            if left <= 0 { stop() }
        }
    }

    private var noteRow: some View {
        Button { noting = true } label: {
            HStack(spacing: 12) {
                CravingCloud(level: 1).frame(width: 34)
                Text("Une envie, là\u{202F}?").font(Jardin.serif(19)).foregroundStyle(Jardin.ink)
                Spacer()
                Text("Noter").font(Jardin.sans(15, weight: .semibold)).foregroundStyle(Jardin.terra)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(Jardin.paper, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Jardin.line))
        }
        .buttonStyle(.plain)
    }

    private var breath: some View {
        TimelineView(.animation(paused: !running || reduceMotion)) { tl in
            let p = running && !reduceMotion ? tl.date.timeIntervalSince(started).truncatingRemainder(dividingBy: 10) / 10 : 0
            let w = p < 0.4 ? ease(p / 0.4) : 1 - ease((p - 0.4) / 0.6)
            let guide = running && !reduceMotion ? 0.8 + 0.2 * w : 0.86
            let cloud = running && !reduceMotion ? 0.9 + 0.22 * w : 1.0
            ZStack {
                Circle().stroke(Jardin.line, lineWidth: 1.5).frame(width: 200, height: 200)
                Circle().stroke(Jardin.terra, lineWidth: 2).frame(width: 196, height: 196).scaleEffect(guide)
                CravingCloud(level: level)
                    .frame(width: 110)
                    .scaleEffect(cloud)
                    .scaleEffect(finished ? shrink * 0.6 : shrink)
                    .offset(y: finished ? -125 : 0)
                    .opacity(finished ? 0 : 1)
                    .animation(reduceMotion ? .easeIn(duration: 1.4) : .timingCurve(0.5, 0, 0.75, 0, duration: 1.4), value: finished)
                Text("+1 envie traversée").font(Jardin.serif(20, weight: .regular)).foregroundStyle(Jardin.terra)
                    .opacity(finished ? 1 : 0)
                    .animation(.easeOut(duration: 0.6).delay(0.8), value: finished)
            }
            .frame(width: 204, height: 204)
        }
    }

    private func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }

    private func start() {
        left = 600; shrink = 1; finished = false
        level = recent.map { min(max($0.intensity - 1, 0), 4) } ?? 3
        started = .now; phase = "Inspire…"; running = true
    }

    private func stop() {
        running = false; level = 0; finished = true
        phase = "Bien joué · elle est passée"
    }
}

private struct CravingSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var intensity = 1
    @State private var trigger = ""
    let noted: (Int) -> Void
    let slipped: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Une envie, là\u{202F}?").font(Jardin.serif(26)).foregroundStyle(Jardin.ink)
            HStack(alignment: .top, spacing: 0) {
                ForEach(0..<5, id: \.self) { i in
                    let w = CGFloat(44 + 8 * i)
                    VStack(spacing: 0) {
                        CravingCloud(level: i)
                            .frame(width: w)
                            .simultaneousGesture(TapGesture().onEnded { intensity = i })
                            .frame(height: 64, alignment: .bottom)
                        Text(intensity == i ? intensityLabels[i] : "")
                            .font(Jardin.sans(13, weight: .semibold)).foregroundStyle(Jardin.terra)
                            .fixedSize().frame(width: w, height: 20).padding(.top, 12)
                    }
                    if i < 4 { Spacer(minLength: 0) }
                }
            }
            .padding(.top, 18)
            Text("Ce qui l'a amenée").font(Jardin.sans(13, weight: .semibold)).foregroundStyle(Jardin.muted).padding(.top, 18)
            FlowLayout(spacing: 8) {
                ForEach(triggers, id: \.self) { t in
                    ChoiceChip(title: t, icon: triggerIcons[t], selected: trigger == t) { trigger = trigger == t ? "" : t }
                }
            }
            .padding(.top, 10)
            Button("Noter l'envie") {
                store.s.cravings.append(Craving(date: .now, intensity: intensity + 1, trigger: trigger))
                noted(intensity + 1)
                dismiss()
            }
            .buttonStyle(PrimaryButtonStyle()).frame(maxWidth: .infinity).padding(.top, 22)
            Button {
                store.s.slips.append(Slip(date: .now, trigger: trigger))
                slipped()
                dismiss()
            } label: {
                Text("J'ai fumé une cigarette").font(Jardin.sans(15, weight: .medium)).foregroundStyle(Jardin.muted)
                    .underline(true, color: Jardin.muted)
            }
            .buttonStyle(.plain).frame(maxWidth: .infinity).padding(.top, 16)
        }
        .padding(24)
        .screenBackground()
        .presentationDetents([.height(500), .large])
        .presentationDragIndicator(.visible)
    }
}

private struct HourChart: View {
    let counts: [Int]

    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 342
            ctx.scaleBy(x: s, y: s)
            let peak = counts.max() ?? 0
            let peakHour = peak > 1 ? counts.firstIndex(of: peak) : nil
            for (h, v) in counts.enumerated() {
                let ht: CGFloat = v == 0 ? 2 : CGFloat(v) / CGFloat(peak) * 56
                let color = h == peakHour ? Jardin.terra : v > 0 ? Jardin.ink : Jardin.line
                ctx.fill(Path(roundedRect: CGRect(x: 4 + CGFloat(h) * 14, y: 74 - ht, width: 6, height: ht), cornerRadius: 2), with: .color(color))
            }
            var base = Path(); base.move(to: CGPoint(x: 0, y: 76.5)); base.addLine(to: CGPoint(x: 342, y: 76.5))
            ctx.stroke(base, with: .color(Jardin.line), lineWidth: 1)
            let labels: [(CGFloat, String, UnitPoint)] = [(0, "0 h", .leading), (7 + 6 * 14, "6 h", .center), (7 + 12 * 14, "12 h", .center), (7 + 18 * 14, "18 h", .center), (342, "24 h", .trailing)]
            for (x, l, a) in labels {
                ctx.draw(Text(l).font(Jardin.sans(11)).foregroundColor(Jardin.muted), at: CGPoint(x: x, y: 94), anchor: a)
            }
            if let p = peakHour {
                ctx.draw(Text("\(p) h").font(Jardin.sans(11, weight: .semibold)).foregroundColor(Jardin.terra),
                         at: CGPoint(x: 7 + CGFloat(p) * 14, y: 74 - 56 - 6), anchor: .bottom)
            }
        }
        .aspectRatio(342.0 / 100.0, contentMode: .fit)
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? 0, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (sv, p) in zip(subviews, arrange(bounds.width, subviews).points) {
            sv.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], size: CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        var pts: [CGPoint] = []
        for sv in subviews {
            let s = sv.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            pts.append(CGPoint(x: x, y: y))
            x += s.width + spacing; rowH = max(rowH, s.height); maxX = max(maxX, x - spacing)
        }
        return (pts, CGSize(width: maxX, height: y + rowH))
    }
}
