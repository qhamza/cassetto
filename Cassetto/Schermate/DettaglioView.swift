import SwiftUI

struct DettaglioView: View {
    let archivio: Archivio
    let id: Bolletta.ID

    @State private var modifica = false
    /// La Rata di cui si sta registrando o correggendo il pagamento.
    @State private var inPagamento: Rata?
    @State private var originaleAperto: Originale?

    var body: some View {
        if let bolletta = archivio.bolletta(id) {
            contenuto(bolletta)
        }
    }

    private func contenuto(_ bolletta: Bolletta) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(bolletta.fornitore)
                        .font(.title3.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text((bolletta.prossimaRata?.importo ?? bolletta.totale).inEuro)
                        .font(.largeTitle.bold())
                        .monospacedDigit()
                    Text(stato(bolletta)).foregroundStyle(Color.testoSecondario)
                }
                if bolletta.rate.count > 1 || bolletta.pagata { rate(bolletta) }
                if let originale = bolletta.originale { rigaOriginale(originale) }
                dati(bolletta)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .background(Color.sfondo)
        .safeAreaInset(edge: .bottom) {
            if let rata = bolletta.prossimaRata {
                Button { inPagamento = rata } label: {
                    Label(azione(bolletta, rata), systemImage: "checkmark")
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
        .sheet(item: $inPagamento) { rata in
            PagamentoView(archivio: archivio, bolletta: bolletta, rata: rata)
        }
        .fullScreenCover(item: $originaleAperto) { originale in
            OriginaleView(originale: originale, nome: bolletta.fornitore)
        }
        #if DEBUG
        .onAppear {
            guard DatiInventati.richiesti else { return }
            switch DatiInventati.schermata {
            case .pagamento: inPagamento = bolletta.prossimaRata
            case .rate: modifica = true
            case .originale: originaleAperto = bolletta.originale
            default: break
            }
        }
        #endif
    }

    private func stato(_ bolletta: Bolletta) -> String {
        guard let rata = bolletta.prossimaRata else { return "Pagata" }
        let scadenza = rata.scadenza.conGiornoDellaSettimana
        let stato = if bolletta.chiedeConferma(rata, al: archivio.oggi) {
            "addebito previsto \(scadenza): è avvenuto?"
        } else if bolletta.addebitoAutomatico {
            "addebito automatico \(scadenza)"
        } else if rata.scaduta(al: archivio.oggi) {
            "scaduta \(scadenza)"
        } else {
            "entro \(scadenza)"
        }
        guard let etichetta = bolletta.etichetta(di: rata) else {
            return stato.prefix(1).uppercased() + stato.dropFirst()
        }
        return "\(etichetta), \(stato)"
    }

    private func azione(_ bolletta: Bolletta, _ rata: Rata) -> String {
        let chiedeConferma = bolletta.chiedeConferma(rata, al: archivio.oggi)
        guard bolletta.rate.count > 1, let numero = bolletta.posizione(di: rata.id) else {
            return chiedeConferma ? "Conferma l'addebito" : "Segna pagata"
        }
        return chiedeConferma ? "Conferma l'addebito della rata \(numero)" : "Segna rata \(numero) pagata"
    }

    /// Ogni Rata si tocca per registrarne il pagamento, correggerlo o toglierlo.
    private func rate(_ bolletta: Bolletta) -> some View {
        let divisa = bolletta.rate.count > 1
        return VStack(alignment: .leading, spacing: 8) {
            Text(divisa ? "Rate" : "Pagamento")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.testoSecondario)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(bolletta.rate.enumerated()), id: \.element.id) { indice, rata in
                    if indice > 0 { Divider().overlay(Color.bordo) }
                    Button { inPagamento = rata } label: {
                        RigaDoppia(
                            titolo: divisa ? "Rata \(indice + 1)" : "Pagata",
                            sottotitolo: (rata.pagataIl ?? rata.scadenza).esteso,
                            valore: rata.importo.inEuro,
                            stato: statoInElenco(bolletta, rata),
                            inEvidenza: rata.pagataIl == nil
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(rata.pagataIl == nil ? "Registra il pagamento" : "Modifica il pagamento")
                }
            }
            .background(.white, in: .rect(cornerRadius: 18))
        }
    }

    private func statoInElenco(_ bolletta: Bolletta, _ rata: Rata) -> String {
        if let pagamento = rata.pagamento {
            let metodo = pagamento.metodo.map { ", \($0.nome.lowercased())" } ?? ""
            return "Pagata\(metodo)"
        }
        if bolletta.chiedeConferma(rata, al: archivio.oggi) { return "Addebito avvenuto?" }
        return rata.scaduta(al: archivio.oggi) ? "Scaduta" : "Da pagare"
    }

    private func rigaOriginale(_ originale: Originale) -> some View {
        Button { originaleAperto = originale } label: {
            HStack(spacing: 14) {
                Image(systemName: originale.formato == .pdf ? "doc" : "photo")
                    .font(.title2)
                    .foregroundStyle(Color.accento)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Documento originale").fontWeight(.semibold)
                    Text(originale.descrizione).font(.footnote).foregroundStyle(Color.testoSecondario)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Color.testoSecondario).accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 68)
            .background(.white, in: .rect(cornerRadius: 18))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func dati(_ bolletta: Bolletta) -> some View {
        let righe = [
            RigaDati("Categoria", bolletta.categoria?.nome),
            RigaDati("Pagamento", bolletta.addebitoAutomatico ? "Addebito automatico" : nil),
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
