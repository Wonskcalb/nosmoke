import SwiftUI

private let nbsp = "\u{00A0}"

// The end of the journey: a recap, then three ways out.
struct JourneyEndView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var confirmStop = false

    var body: some View {
        let r = store.s.journeyRecap(.now)
        VStack(alignment: .leading, spacing: 0) {
            Text("Ton parcours").font(Jardin.serif(34)).padding(.top, 28)
            Text("\(r.smokeFreeDays)\(nbsp)jours sans fumer · \(euros(r.saved)) gardés · \(r.cravings) envie\(r.cravings > 1 ? "s" : "") traversée\(r.cravings > 1 ? "s" : "")")
                .font(Jardin.sans(15)).foregroundStyle(Jardin.muted).padding(.top, 8)
            Text("L'appli est là pour qu'on s'en passe un jour. Tu peux la garder en mode léger, avec seulement le bilan du dimanche, ou t'arrêter ici.")
                .font(Jardin.sans(15)).padding(.top, 18)
            Spacer()
            choice("Continuer en mode léger", primary: true) { store.s.chooseLightMode(.now); Reminders.refreshIfAllowed(store.s); dismiss() }
            choice("J'arrête ici", primary: false) { confirmStop = true }
            Button("Plus tard") { store.s.postponeJourneyEnd(.now); dismiss() }
                .font(Jardin.sans(14)).foregroundStyle(Jardin.muted).frame(maxWidth: .infinity).padding(.top, 14)
        }
        .padding(.horizontal, 24).padding(.bottom, 24)
        .screenBackground()
        .confirmationDialog("Arrêter ici\u{202F}?", isPresented: $confirmStop, titleVisibility: .visible) {
            Button("Oui, j'arrête ici", role: .destructive) {
                store.s.endJourney(.now)
                Reminders.refreshIfAllowed(store.s)
                dismiss()
                store.farewell = true
            }
            Button("Pas encore", role: .cancel) {}
        } message: {
            Text("Tous les rappels s'arrêtent. Ton journal reste là tant que tu ne l'effaces pas.")
        }
    }

    private func choice(_ title: String, primary: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(Jardin.sans(16, weight: .semibold)).foregroundStyle(primary ? Jardin.paper : Jardin.ink)
                .frame(maxWidth: .infinity).frame(height: 52)
                .background(primary ? Jardin.terra : .clear, in: Capsule())
                .overlay(Capsule().strokeBorder(primary ? .clear : Jardin.ink, lineWidth: 1.5))
        }
        .buttonStyle(.plain).padding(.top, 10)
    }
}

// The closing screen: a short scene, then the way to erase the data and delete the app.
struct FarewellView: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var firstConfirm = false
    @State private var secondConfirm = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Text(store.erased ? "C'est fait." : "Merci d'avoir été là.").font(Jardin.serif(34)).padding(.top, 24)
                .opacity(shown ? 1 : 0)
            Text(store.erased
                 ? "Tout est effacé. Tu peux supprimer l'appli\u{202F}: appui long sur son icône, puis « Supprimer l'app »."
                 : "Tu peux effacer tes données de l'appli, puis la supprimer. Ou la garder telle quelle, sans rappel.")
                .font(Jardin.sans(15)).foregroundStyle(Jardin.muted).multilineTextAlignment(.center).padding(.top, 10)
                .opacity(shown ? 1 : 0)
            Spacer()
            if !store.erased {
                ShareLink(item: store.summary()) {
                    Text("Garder un résumé").font(Jardin.sans(16, weight: .semibold)).foregroundStyle(Jardin.ink)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .overlay(Capsule().strokeBorder(Jardin.ink, lineWidth: 1.5))
                }
                Button { firstConfirm = true } label: {
                    Text("Effacer mes données").font(Jardin.sans(16, weight: .semibold)).foregroundStyle(Jardin.paper)
                        .frame(maxWidth: .infinity).frame(height: 52).background(Jardin.terra, in: Capsule())
                }
                .buttonStyle(.plain).padding(.top, 10)
                Button("Garder mes données") { store.farewell = false }
                    .font(Jardin.sans(14)).foregroundStyle(Jardin.muted).padding(.top, 14)
            }
        }
        .padding(.horizontal, 24).padding(.bottom, 24)
        .screenBackground()
        .overlay(alignment: .top) { if !store.erased { Confetti(fall: shown && !reduceMotion) } }
        .onAppear { withAnimation(reduceMotion ? nil : .easeIn(duration: 1.2).delay(0.4)) { shown = true } }
        .confirmationDialog("Effacer toutes tes données\u{202F}?", isPresented: $firstConfirm, titleVisibility: .visible) {
            Button("Continuer", role: .destructive) { secondConfirm = true }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Journal, envies, tirelire, plan : tout disparaît de cet appareil.")
        }
        .confirmationDialog("Vraiment\u{202F}?", isPresented: $secondConfirm, titleVisibility: .visible) {
            Button("Oui, tout effacer", role: .destructive) { store.eraseEverything() }
            Button("Non, je garde", role: .cancel) {}
        } message: {
            Text("C'est définitif, il n'y a pas de retour en arrière.")
        }
    }
}

// A few pieces of paper, dropped once. With Reduce Motion they stay out of sight.
private struct Confetti: View {
    var fall: Bool
    private let pieces: [(x: Double, delay: Double, size: Double, terra: Bool)] = (0..<24).map { (i: Int) -> (x: Double, delay: Double, size: Double, terra: Bool) in
        let x = Double((i * 37) % 100) / 100
        let delay = Double(i % 6) * 0.15
        let size = 6 + Double(i % 3) * 2
        return (x, delay, size, i % 3 != 0)
    }

    var body: some View {
        GeometryReader { g in
            ForEach(pieces.indices, id: \.self) { i in
                let p = pieces[i]
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(p.terra ? Jardin.terra : Jardin.ink)
                    .frame(width: p.size, height: p.size * 1.6)
                    .rotationEffect(.degrees(fall ? Double(i * 47 % 180) : 0))
                    .position(x: g.size.width * p.x, y: fall ? g.size.height * 0.75 : -20)
                    .opacity(fall ? 0 : 1)
                    .animation(.easeIn(duration: 1.8).delay(p.delay), value: fall)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
