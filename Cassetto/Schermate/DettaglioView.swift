import SwiftUI

struct DettaglioView: View {
    let archivio: Archivio
    let id: Bolletta.ID
    let segnaPagata: (_ rata: Rata.ID, _ fornitore: String) -> Void

    @State private var modifica = false

    var body: some View {
        if let bolletta = archivio.bolletta(id), let rata = bolletta.rate.first {
            contenuto(bolletta, rata)
        }
    }

    private func contenuto(_ bolletta: Bolletta, _ rata: Rata) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(bolletta.fornitore)
                        .font(.title3.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text(rata.importo.inEuro)
                        .font(.largeTitle.bold())
                        .monospacedDigit()
                    Text(stato(rata)).foregroundStyle(Color.testoSecondario)
                }
                dati(bolletta)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .background(Color.sfondo)
        .safeAreaInset(edge: .bottom) {
            if rata.pagataIl == nil {
                Button { segnaPagata(rata.id, bolletta.fornitore) } label: {
                    Label("Segna pagata", systemImage: "checkmark")
                }
                .buttonStyle(StilePrincipale())
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Modifica") { modifica = true }
        }
        .sheet(isPresented: $modifica) {
            ModuloBollettaView(archivio: archivio, modifica: id)
        }
    }

    private func stato(_ rata: Rata) -> String {
        if let pagataIl = rata.pagataIl { return "Pagata il \(pagataIl.esteso)" }
        let scadenza = rata.scadenza.conGiornoDellaSettimana
        return rata.scadenza < archivio.oggi ? "Scaduta \(scadenza)" : "Entro \(scadenza)"
    }

    @ViewBuilder
    private func dati(_ bolletta: Bolletta) -> some View {
        let voci = [
            Voce("Categoria", bolletta.categoria?.nome),
            Voce("Periodo", bolletta.periodo),
            Voce("Numero", bolletta.numero),
            Voce("Note", bolletta.note),
        ].compactMap(\.self)

        if !voci.isEmpty {
            VStack(spacing: 0) {
                ForEach(voci) { voce in
                    if voce.id != voci.first?.id { Divider().overlay(Color.bordo) }
                    // Affiancati se c'è posto, altrimenti uno sotto l'altro.
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            etichetta(voce.nome)
                            Spacer(minLength: 16)
                            valore(voce.valore).lineLimit(1)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            etichetta(voce.nome)
                            valore(voce.valore)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 16)
            .background(.white, in: .rect(cornerRadius: 18))
        }
    }

    private func etichetta(_ testo: String) -> some View {
        Text(testo).foregroundStyle(Color.testoSecondario)
    }

    private func valore(_ testo: String) -> some View {
        Text(testo).fontWeight(.semibold)
    }
}

/// Una riga di dati; non esiste se il valore manca.
private struct Voce: Identifiable {
    let nome: String
    let valore: String
    var id: String { nome }

    init?(_ nome: String, _ valore: String?) {
        guard let valore else { return nil }
        self.nome = nome
        self.valore = valore
    }
}
