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
        return rata.scaduta(al: archivio.oggi) ? "Scaduta \(scadenza)" : "Entro \(scadenza)"
    }

    @ViewBuilder
    private func dati(_ bolletta: Bolletta) -> some View {
        let righe = [
            RigaDati("Categoria", bolletta.categoria?.nome),
            RigaDati("Periodo", bolletta.periodo),
            RigaDati("Numero", bolletta.numero),
            RigaDati("Note", bolletta.note),
        ].compactMap(\.self)

        if !righe.isEmpty {
            VStack(spacing: 0) {
                ForEach(righe) { riga in
                    if riga.id != righe.first?.id { Divider().overlay(Color.bordo) }
                    // Affiancati se c'è posto, altrimenti uno sotto l'altro.
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            etichetta(riga.nome)
                            Spacer(minLength: 16)
                            valore(riga.valore)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            etichetta(riga.nome)
                            valore(riga.valore)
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
private struct RigaDati: Identifiable {
    let nome: String
    let valore: String
    var id: String { nome }

    init?(_ nome: String, _ valore: String?) {
        guard let valore else { return nil }
        self.nome = nome
        self.valore = valore
    }
}
