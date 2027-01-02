import SwiftUI

enum Scheda: CaseIterable {
    case daPagare, archivio, cerca

    var titolo: String {
        switch self {
        case .daPagare: "Da pagare"
        case .archivio: "Archivio"
        case .cerca: "Cerca"
        }
    }

    var simbolo: String {
        switch self {
        case .daPagare: "calendar"
        case .archivio: "archivebox"
        case .cerca: "magnifyingglass"
        }
    }
}

/// Le schermate che si aprono sopra una scheda.
enum Destinazione: Hashable {
    case bolletta(Bolletta.ID)
    case daCompletare
}

/// L'ultimo pagamento registrato, finché si può annullare con un tocco.
private struct PagamentoRecente: Equatable {
    let rata: Rata.ID
    /// Per esempio "Condominio, rata 1".
    let nome: String
}

struct RadiceView: View {
    let archivio: Archivio

    @State private var scheda = Scheda.daPagare
    @State private var percorso: [Destinazione] = []
    @State private var aggiungi = false
    @State private var inConferma: DaCompletare?
    @State private var recente: PagamentoRecente?
    @State private var erroreDiSalvataggio = false
    @Environment(\.scenePhase) private var fase

    var body: some View {
        NavigationStack(path: $percorso) {
            contenuto
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.sfondo)
                .safeAreaInset(edge: .bottom) {
                    VStack(spacing: 12) {
                        if let recente { avviso(recente) }
                        BarraView(scheda: $scheda) { aggiungi = true }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
                .navigationTitle(scheda.titolo)
                .toolbarVisibility(.hidden, for: .navigationBar)
                .navigationDestination(for: Destinazione.self) { destinazione in
                    switch destinazione {
                    case .bolletta(let id): DettaglioView(archivio: archivio, id: id)
                    case .daCompletare: DaCompletareView(archivio: archivio) { inConferma = $0 }
                    }
                }
        }
        .sheet(isPresented: $aggiungi) {
            AggiungiView(archivio: archivio)
        }
        .sheet(item: $inConferma) { elemento in
            ModuloBollettaView(archivio: archivio, completa: elemento)
        }
        .alert("Modifica non salvata", isPresented: $erroreDiSalvataggio) {
        } message: {
            Text("I dati sono rimasti com'erano. Riprova.")
        }
        .task(id: recente) {
            // Con VoiceOver raggiungere il pulsante richiede più tempo: resta fino all'azione successiva.
            guard recente != nil, !UIAccessibility.isVoiceOverRunning else { return }
            try? await Task.sleep(for: .seconds(8))
            if !Task.isCancelled { recente = nil }
        }
        .onChange(of: percorso) {
            // Dal dettaglio il pagamento può cambiare: "Annulla" non deve cancellare la correzione.
            recente = nil
        }
        .onChange(of: fase) {
            if fase == .active { archivio.aggiornaOggi() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            archivio.aggiornaOggi()
        }
        #if DEBUG
        .onAppear(perform: mostraSchermataRichiesta)
        #endif
    }

    @ViewBuilder
    private var contenuto: some View {
        switch scheda {
        case .daPagare:
            DaPagareView(archivio: archivio, completa: { inConferma = $0 }, segnaPagata: { segnaPagata($0) })
        case .archivio:
            ArchivioView(archivio: archivio) { inConferma = $0 }
        case .cerca:
            ContentUnavailableView(
                "Cerca", systemImage: Scheda.cerca.simbolo,
                description: Text("Qui potrai cercare tra le tue bollette e i tuoi documenti.")
            )
        }
    }

    private func avviso(_ pagamento: PagamentoRecente) -> some View {
        HStack {
            Text("\(pagamento.nome) pagata oggi")
                .font(.subheadline)
            Spacer(minLength: 8)
            Button("Annulla") { annulla(pagamento) }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.accentoSuScuro)
                .frame(minWidth: 44, minHeight: 44)
        }
        .foregroundStyle(.white)
        .padding(.leading, 18)
        .padding(.trailing, 14)
        .padding(.vertical, 4)
        .background(Color.testo, in: .rect(cornerRadius: 26))
        .transition(.opacity)
    }

    private func segnaPagata(_ riga: DaPagare.Riga) {
        let nome = archivio.bolletta(riga.bolletta)?.nome(di: riga.rata) ?? riga.fornitore
        do {
            try withAnimation {
                try archivio.segnaPagata(riga.rata.id)
                recente = PagamentoRecente(rata: riga.rata.id, nome: nome)
            }
            AccessibilityNotification.Announcement("\(nome) pagata oggi. Puoi annullare in basso.").post()
        } catch {
            erroreDiSalvataggio = true
        }
    }

    private func annulla(_ pagamento: PagamentoRecente) {
        do {
            try withAnimation {
                try archivio.annullaPagamento(pagamento.rata)
                recente = nil
            }
            AccessibilityNotification.Announcement("\(pagamento.nome) è di nuovo da pagare.").post()
        } catch {
            erroreDiSalvataggio = true
        }
    }

    #if DEBUG
    private func mostraSchermataRichiesta() {
        guard DatiInventati.richiesti else { return }
        switch DatiInventati.schermata {
        case .daPagare: break
        case .archivio: scheda = .archivio
        case .dettaglio, .rate, .pagamento, .originale:
            percorso = archivio.daPagare.gruppi.flatMap(\.righe).filter { $0.totaleRate > 1 }.prefix(1)
                .map { .bolletta($0.bolletta) }
        case .aggiungi, .modulo: aggiungi = true
        case .conferma: inConferma = archivio.daCompletare.first
        }
    }
    #endif
}
