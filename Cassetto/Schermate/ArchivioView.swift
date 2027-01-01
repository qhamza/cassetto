import SwiftUI

/// Tutte le Bollette, anche quelle Pagate. Le Categorie e gli altri elementi arrivano con le prossime tappe.
struct ArchivioView: View {
    let archivio: Archivio

    var body: some View {
        let bollette = archivio.tutteLeBollette
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Archivio")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                if bollette.isEmpty {
                    ContentUnavailableView(
                        "Archivio vuoto", systemImage: Scheda.archivio.simbolo,
                        description: Text("Qui trovi le tue bollette, anche dopo averle pagate.")
                    )
                    .padding(.top, 80)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(bollette) { bolletta in
                            if bolletta.id != bollette.first?.id { Divider().overlay(Color.bordo) }
                            NavigationLink(value: bolletta.id) { riga(bolletta) }
                                .buttonStyle(.plain)
                        }
                    }
                    .background(.white, in: .rect(cornerRadius: 18))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }

    private func riga(_ bolletta: Bolletta) -> some View {
        RigaDoppia(
            titolo: bolletta.fornitore,
            sottotitolo: bolletta.riepilogo,
            valore: bolletta.totale.inEuro,
            stato: bolletta.pagata ? "Pagata" : "Da pagare",
            inEvidenza: !bolletta.pagata
        )
    }
}
