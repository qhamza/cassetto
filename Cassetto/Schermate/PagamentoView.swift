import SwiftUI

/// Registra il pagamento di una Rata, oppure corregge o toglie quello già registrato.
struct PagamentoView: View {
    let archivio: Archivio
    let bolletta: Bolletta
    let rata: Rata

    @State private var data: Giorno
    @State private var metodo: MetodoDiPagamento?
    @State private var erroreDiSalvataggio = false
    @Environment(\.dismiss) private var chiudi

    init(archivio: Archivio, bolletta: Bolletta, rata: Rata) {
        self.archivio = archivio
        self.bolletta = bolletta
        self.rata = rata
        _data = State(initialValue: rata.pagataIl ?? archivio.oggi)
        _metodo = State(initialValue: rata.pagamento?.metodo)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(bolletta.nome(di: rata))
                            .font(.title3.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        Text(rata.importo.inEuro).font(.largeTitle.bold()).monospacedDigit()
                        Text("Scadenza: \(rata.scadenza.esteso)").foregroundStyle(Color.testoSecondario)
                    }

                    if bolletta.chiedeConferma(rata, al: archivio.oggi) {
                        Text("Controlla sul conto che il prelievo sia avvenuto, poi confermalo qui.")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(Color.accentoTenue, in: .rect(cornerRadius: 18))
                    }

                    DatePicker(
                        "Data del pagamento", selection: istante,
                        in: ...archivio.oggi.istante(in: .delTelefono), displayedComponents: .date
                    )
                    .environment(\.calendar, .delTelefono)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.white, in: .rect(cornerRadius: 18))

                    if !bolletta.addebitoAutomatico {
                        SceltaView(
                            "Metodo (facoltativo)", voci: MetodoDiPagamento.allCases, scelta: $metodo, nome: \.nome
                        )
                    }

                    if rata.pagataIl != nil {
                        Button("Riporta a non pagata") {
                            salva { try archivio.annullaPagamento(rata.id) }
                        }
                        .foregroundStyle(Color.scaduto)
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .background(Color.sfondo)
            .safeAreaInset(edge: .bottom) {
                Button(azione) {
                    salva { try archivio.registra(Pagamento(data: data, metodo: metodo), per: rata.id) }
                }
                .buttonStyle(StilePrincipale())
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .navigationTitle("Pagamento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { chiudi() }
                }
            }
        }
        .alert("Modifica non salvata", isPresented: $erroreDiSalvataggio) {
        } message: {
            Text("I dati sono rimasti com'erano. Riprova.")
        }
    }

    private var azione: String {
        if rata.pagataIl != nil { return "Salva modifiche" }
        return bolletta.addebitoAutomatico ? "Conferma l'addebito" : "Conferma il pagamento"
    }

    private var istante: Binding<Date> {
        Binding {
            data.istante(in: .delTelefono)
        } set: {
            data = Giorno($0, in: .delTelefono)
        }
    }

    private func salva(_ modifica: () throws -> Void) {
        do {
            try modifica()
            chiudi()
        } catch {
            erroreDiSalvataggio = true
        }
    }
}
