import SwiftUI

// "Customize patch sites": the places the patch rotates through, in order.
// Patches already logged keep the name they were saved with, so nothing here touches the Journal.
struct PatchSitesView: View {
    @EnvironmentObject var store: Store
    @State private var selecting = false
    @State private var selection = Set<String>()
    @State private var newSite = ""
    @State private var confirmDelete = false
    @FocusState private var adding: Bool

    private var list: [String] { store.s.sites }
    private var canDeleteSelection: Bool { !selection.isEmpty && selection.count < list.count }

    var body: some View {
        List(selection: selecting ? $selection : nil) {
            Section {
                ForEach(list, id: \.self) { site in
                    Text(site).font(Jardin.sans(16)).foregroundStyle(Jardin.ink)
                        .listRowBackground(Jardin.paper)
                        .deleteDisabled(selecting || list.count <= 1)
                }
                .onDelete { offsets in store.s.removeSites(Set(offsets.map { list[$0] })) }
                .onMove { store.s.moveSites(from: $0, to: $1) }
            } footer: {
                Text("Le patch passe d'un endroit au suivant, dans cet ordre. Les patchs déjà posés gardent leur endroit dans le journal, même s'il quitte la liste. « Modifier » permet de réordonner et de supprimer plusieurs endroits. Garde au moins un endroit.")
                    .font(Jardin.sans(13)).foregroundStyle(Jardin.muted)
            }
            if !selecting {
                Section {
                    HStack {
                        TextField("Ajouter un endroit", text: $newSite)
                            .focused($adding)
                            .submitLabel(.done)
                            .onSubmit(add)
                        Button("Ajouter", action: add)
                            .disabled(!store.s.canAddSite(newSite))
                    }
                    .listRowBackground(Jardin.paper)
                    if store.s.patchSites != nil {
                        Button("Remettre la liste de départ") { store.s.resetSites() }
                            .foregroundStyle(Jardin.terra)
                            .listRowBackground(Jardin.paper)
                    }
                }
            }
        }
        .environment(\.editMode, .constant(selecting ? .active : .inactive))
        .themedForm()
        .navigationTitle("Endroits du patch")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar) // the floating tab bar would cover the bin
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(selecting ? "OK" : "Modifier") {
                    selecting.toggle()
                    selection = []
                }
            }
            if selecting {
                ToolbarItem(placement: .bottomBar) {
                    Button(role: .destructive) { confirmDelete = true } label: { Image(systemName: "trash") }
                        .disabled(!canDeleteSelection)
                        .accessibilityLabel("Supprimer la sélection")
                }
            }
        }
        .confirmationDialog("Supprimer \(selection.count) endroit(s) ?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) {
                store.s.removeSites(selection)
                selection = []
                selecting = false
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func add() {
        if store.s.addSite(newSite) { newSite = "" }
        adding = false
    }
}
