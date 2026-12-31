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

/// L'ultimo pagamento registrato, finché si può annullare con un tocco.
private struct PagamentoRecente: Equatable {
    let rata: Rata.ID
    let fornitore: String
}

struct RadiceView: View {
    let archivio: Archivio

    @State private var scheda = Scheda.daPagare
    @State private var percorso: [Bolletta.ID] = []
    @State private var aggiungi = false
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
                .navigationDestination(for: Bolletta.ID.self) { id in
                    DettaglioView(archivio: archivio, id: id) { rata, fornitore in
                        percorso = []
                        segnaPagata(rata, di: fornitore)
                    }
                }
        }
        .sheet(isPresented: $aggiungi) {
            ModuloBollettaView(archivio: archivio)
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
            DaPagareView(archivio: archivio) { segnaPagata($0.rata.id, di: $0.fornitore) }
        case .archivio:
            ContentUnavailableView(
                "Archivio", systemImage: Scheda.archivio.simbolo,
                description: Text("Qui potrai sfogliare tutto ciò che hai conservato.")
            )
        case .cerca:
            ContentUnavailableView(
                "Cerca", systemImage: Scheda.cerca.simbolo,
                description: Text("Qui potrai cercare tra le tue bollette e i tuoi documenti.")
            )
        }
    }

    private func avviso(_ pagamento: PagamentoRecente) -> some View {
        HStack {
            Text("\(pagamento.fornitore) pagata oggi")
                .font(.subheadline)
            Spacer(minLength: 8)
            Button("Annulla") { annulla(pagamento) }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 159 / 255, green: 224 / 255, blue: 236 / 255))
                .frame(minWidth: 44, minHeight: 44)
        }
        .foregroundStyle(.white)
        .padding(.leading, 18)
        .padding(.trailing, 14)
        .padding(.vertical, 4)
        .background(Color.testo, in: .rect(cornerRadius: 26))
        .transition(.opacity)
    }

    private func segnaPagata(_ rata: Rata.ID, di fornitore: String) {
        do {
            try withAnimation {
                try archivio.segnaPagata(rata)
                recente = PagamentoRecente(rata: rata, fornitore: fornitore)
            }
            AccessibilityNotification.Announcement("\(fornitore) pagata oggi. Puoi annullare in basso.").post()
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
            AccessibilityNotification.Announcement("\(pagamento.fornitore) è di nuovo da pagare.").post()
        } catch {
            erroreDiSalvataggio = true
        }
    }

    #if DEBUG
    private func mostraSchermataRichiesta() {
        guard DatiInventati.richiesti else { return }
        switch DatiInventati.schermata {
        case .daPagare: break
        case .dettaglio: percorso = archivio.daPagare.gruppi.dropFirst().first?.righe.prefix(1).map(\.bolletta) ?? []
        case .modulo: aggiungi = true
        }
    }
    #endif
}
