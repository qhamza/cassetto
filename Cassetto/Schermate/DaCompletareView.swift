import SwiftUI

/// Gli elementi con i dati ancora da confermare, quando sono più di uno.
struct DaCompletareView: View {
    let archivio: Archivio
    let completa: (DaCompletare) -> Void

    var body: some View {
        ScrollView {
            if archivio.daCompletare.isEmpty {
                ContentUnavailableView("Niente da completare", systemImage: "checkmark.circle")
                    .padding(.top, 80)
            } else {
                ElencoDaCompletare(elementi: archivio.daCompletare, completa: completa).padding(20)
            }
        }
        .frame(maxWidth: .infinity)
        .background(Color.sfondo)
        .navigationTitle("Da completare")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Ogni riga mostra la prima pagina: spesso è l'unico modo di riconoscere l'elemento.
struct ElencoDaCompletare: View {
    let elementi: [DaCompletare]
    let completa: (DaCompletare) -> Void

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(elementi) { elemento in
                if elemento.id != elementi.first?.id { Divider().overlay(Color.bordo) }
                Button { completa(elemento) } label: { riga(elemento) }
                    .buttonStyle(.plain)
            }
        }
        .background(.white, in: .rect(cornerRadius: 18))
    }

    private func riga(_ elemento: DaCompletare) -> some View {
        HStack(spacing: 0) {
            if let originale = elemento.originale {
                MiniaturaView(originale: originale, larghezza: 42, altezza: 56)
                    .padding(.leading, 16)
                    .padding(.vertical, 8)
            }
            RigaDoppia(
                titolo: elemento.nome ?? "Bolletta senza fornitore",
                sottotitolo: "Aggiunta il \(elemento.aggiuntoIl.esteso)",
                stato: "Da completare",
                inEvidenza: true
            )
        }
        .contentShape(.rect)
    }
}
