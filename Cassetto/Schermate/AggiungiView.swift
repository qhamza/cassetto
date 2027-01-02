import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Le strade per aggiungere una Bolletta. Ciò che arriva si salva subito; i dati si confermano dopo, qui o più tardi.
struct AggiungiView: View {
    private enum Passo {
        case scelta, aMano
        case conferma(DaCompletare)
    }

    fileprivate enum Attivita {
        /// Si può annullare: con iCloud lento può durare molto.
        case lettura
        case salvataggio
    }

    let archivio: Archivio

    @State private var passo: Passo
    @State private var attivita: Attivita?
    @State private var lettura: Task<Void, Never>?
    @State private var scanner = false
    @State private var esitoScansione: Result<Scansione, any Error>?
    /// Esiste solo in memoria: resta qui finché non è salvata o la persona non la scarta.
    @State private var scansioneNonSalvata: Scansione?
    @State private var libreria = false
    @State private var foto: PhotosPickerItem?
    @State private var selettoreFile = false
    @State private var fotocameraNegata = false
    /// Perché il documento non è stato aggiunto. È scritto nel foglio e non in un avviso di sistema,
    /// che andrebbe perso se il selettore si sta ancora chiudendo.
    @State private var problema: String?
    @Environment(\.dismiss) private var chiudi
    @Environment(\.openURL) private var apri
    @Environment(\.dynamicTypeSize) private var dimensione

    init(archivio: Archivio) {
        self.archivio = archivio
        var passo = Passo.scelta
        #if DEBUG
        if DatiInventati.richiesti, DatiInventati.schermata == .modulo { passo = .aMano }
        #endif
        _passo = State(initialValue: passo)
    }

    var body: some View {
        conAvviso
            .presentationDetents(altezze)
            .fullScreenCover(isPresented: $scanner, onDismiss: scansioneFinita) {
                ScansioneView { esito in
                    esitoScansione = esito
                    scanner = false
                }
                .ignoresSafeArea()
            }
            // Il selettore di sistema dà accesso alla sola foto scelta: non serve alcun permesso.
            // `.current` evita che iOS la converta in un altro formato.
            .photosPicker(
                isPresented: $libreria, selection: $foto, matching: .images, preferredItemEncoding: .current
            )
            .onChange(of: foto) { fotoScelta() }
            .fileImporter(isPresented: $selettoreFile, allowedContentTypes: [.pdf, .image]) { fileScelto($0) }
    }

    private var conAvviso: some View {
        contenuto
            .alert("Fotocamera non attiva", isPresented: $fotocameraNegata) {
                Button("Apri Impostazioni") {
                    if let impostazioni = URL(string: UIApplication.openSettingsURLString) { apri(impostazioni) }
                }
                Button("Non ora", role: .cancel) {}
            } message: {
                Text(
                    "Per scansionare, attiva Fotocamera nelle impostazioni di Cassetto. "
                        + "Intanto puoi scegliere una foto o importare un file."
                )
            }
    }

    @ViewBuilder
    private var contenuto: some View {
        switch passo {
        case .scelta: scelta
        case .aMano: ModuloBollettaView(archivio: archivio)
        case .conferma(let elemento): ModuloBollettaView(archivio: archivio, completa: elemento)
        }
    }

    private var altezze: Set<PresentationDetent> {
        if case .scelta = passo, !dimensione.isAccessibilitySize { [.fraction(0.7), .large] } else { [.large] }
    }

    // MARK: Scelta

    private var scelta: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let scansione = scansioneNonSalvata {
                    nonSalvata(scansione)
                } else {
                    strade
                }
            }
            .padding(20)
        }
        .background(.white)
        .foregroundStyle(Color.testo)
        .disabled(attivita != nil)
        .interactiveDismissDisabled(attivita != nil || scansioneNonSalvata != nil)
        .overlay {
            if let attivita { attesa(attivita) }
        }
    }

    private func attesa(_ attivita: Attivita) -> some View {
        VStack(spacing: 12) {
            ProgressView(attivita.testo)
            if attivita == .lettura {
                Button("Annulla", action: annullaLettura)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accento)
                    .frame(minWidth: 88, minHeight: 44)
            }
        }
        .padding(24)
        .background(.white, in: .rect(cornerRadius: 18))
        .shadow(color: .testo.opacity(0.16), radius: 12, y: 6)
    }

    @ViewBuilder
    private var strade: some View {
        HStack {
            Text("Aggiungi").font(.title.bold()).accessibilityAddTraits(.isHeader)
            Spacer()
            Button { chiudi() } label: {
                Image(systemName: "xmark")
                    .fontWeight(.semibold)
                    .frame(width: 44, height: 44)
                    .background(Color.sfondo, in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Chiudi")
        }
        if let problema { riquadro("Documento non aggiunto", problema) }
        pulsanteScansiona
        strada("Scegli una foto", "Dalla libreria", simbolo: "photo", azione: scegliFoto)
        strada("Importa un file", "PDF o immagine", simbolo: "doc", azione: scegliFile)
        strada("Inserisci a mano", "Una bolletta senza documento", simbolo: "pencil") {
            withAnimation { passo = .aMano }
        }
    }

    /// Finché la scansione non è al sicuro si può solo riprovare o scartarla, così non si perde per sbaglio.
    @ViewBuilder
    private func nonSalvata(_ scansione: Scansione) -> some View {
        riquadro(
            "Scansione non salvata", "Le pagine sono ancora qui. Controlla di avere spazio libero, poi riprova."
        )
        Button("Riprova") { salva(scansione) }.buttonStyle(StilePrincipale())
        Button("Scarta") { scansioneNonSalvata = nil }
            .foregroundStyle(Color.scaduto)
            .frame(maxWidth: .infinity, minHeight: 44)
    }

    private func riquadro(_ titolo: String, _ testo: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "exclamationmark.circle").accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titolo).fontWeight(.semibold)
                Text(testo).font(.subheadline)
            }
        }
        .foregroundStyle(Color.scaduto)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(Color.scaduto, lineWidth: 1.5) }
    }

    private var pulsanteScansiona: some View {
        Button(action: scansiona) {
            VStack(alignment: .leading, spacing: 20) {
                Image(systemName: "doc.viewfinder").font(.system(size: 48, weight: .light)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Scansiona").font(.title2.bold())
                    Text("Anche più pagine").font(.subheadline)
                }
                .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
            .padding(20)
            .background(Color.accento, in: .rect(cornerRadius: 24))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func strada(
        _ titolo: String, _ spiegazione: String, simbolo: String, azione: @escaping () -> Void
    ) -> some View {
        Button(action: azione) {
            HStack(spacing: 14) {
                Image(systemName: simbolo)
                    .font(.title2)
                    .foregroundStyle(Color.accento)
                    .frame(width: 30)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(titolo).fontWeight(.semibold)
                    Text(spiegazione).font(.footnote).foregroundStyle(Color.testoSecondario)
                }
                .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
            .background(Color.sfondo, in: .rect(cornerRadius: 18))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    // MARK: Strade

    private func scansiona() {
        #if DEBUG
        if let scansione = ArriviDiProva.scansione {
            esitoScansione = .success(scansione)
            return scansioneFinita()
        }
        #endif
        problema = nil
        Task {
            switch await Fotocamera.verifica() {
            case .pronta: scanner = true
            case .negata: fotocameraNegata = true
            case .assente: segnala("Questo dispositivo non può scansionare. Scegli una foto o importa un file.")
            }
        }
    }

    private func scansioneFinita() {
        guard let esito = esitoScansione else { return }
        esitoScansione = nil
        switch esito {
        case .success(let scansione): salva(scansione)
        case .failure: segnala("La scansione si è interrotta. Riprova.")
        }
    }

    private func scegliFoto() {
        libreria = true
    }

    private func fotoScelta() {
        guard let scelta = foto else { return }
        // Così si può riscegliere la stessa foto.
        foto = nil
        importa {
            guard let dati = try await scelta.loadTransferable(type: Data.self) else {
                throw OriginaleNonValido.illeggibile
            }
            return dati
        }
    }

    private func scegliFile() {
        #if DEBUG
        if let file = ArriviDiProva.file { return fileScelto(.success(file)) }
        #endif
        selettoreFile = true
    }

    private func fileScelto(_ esito: Result<URL, any Error>) {
        importa { try await Self.leggi(esito.get()) }
    }

    /// Un file scelto in File è fuori dall'app: si può leggere solo tra questi due avvisi al sistema,
    /// e il coordinatore lo scarica se è ancora su un servizio remoto.
    @concurrent
    private static func leggi(_ file: URL) async throws -> Data {
        // `cancel()` si può chiamare da qualsiasi thread: è fatto per interrompere un'attesa in corso altrove.
        nonisolated(unsafe) let coordinatore = NSFileCoordinator()
        return try await withTaskCancellationHandler {
            try leggi(file, con: coordinatore)
        } onCancel: {
            coordinatore.cancel()
        }
    }

    private nonisolated static func leggi(_ file: URL, con coordinatore: NSFileCoordinator) throws -> Data {
        let protetto = file.startAccessingSecurityScopedResource()
        defer { if protetto { file.stopAccessingSecurityScopedResource() } }

        var errore: NSError?
        var lettura: Result<Data, any Error>?
        coordinatore.coordinate(readingItemAt: file, error: &errore) { url in
            lettura = Result { try Data(contentsOf: url) }
        }
        if let errore { throw errore }
        guard let lettura else { throw CocoaError(.fileReadUnknown) }
        return try lettura.get()
    }

    // MARK: Salvataggio

    private func importa(_ leggi: @escaping @MainActor () async throws -> Data) {
        problema = nil
        attivita = .lettura
        annuncia(Attivita.lettura.testo)
        lettura = Task {
            do {
                let dati = try await leggi()
                // Da qui in poi non si annulla più: il pulsante sparisce nello stesso istante.
                guard !Task.isCancelled else { return }
                try await concludi { try await archivio.aggiungi(dati) }
            } catch {
                // Chi ha annullato può già aver scelto altro.
                guard !Task.isCancelled else { return }
                attivita = nil
                segnala(
                    (error as? OriginaleNonValido)?.messaggio
                        ?? "Non sono riuscito a leggere o salvare il documento. Riprova."
                )
            }
        }
    }

    private func annullaLettura() {
        lettura?.cancel()
        attivita = nil
    }

    private func salva(_ scansione: Scansione) {
        problema = nil
        Task {
            do {
                try await concludi { try await archivio.aggiungi(scansione) }
                scansioneNonSalvata = nil
            } catch {
                attivita = nil
                scansioneNonSalvata = scansione
                annuncia("Scansione non salvata. Puoi riprovare.")
            }
        }
    }

    /// Salva e passa alla conferma dei dati, anche se intanto la persona esce dall'app.
    private func concludi(_ salva: @MainActor () async throws -> DaCompletare.ID) async throws {
        attivita = .salvataggio
        annuncia(Attivita.salvataggio.testo)
        let tempo = TempoInBackground()
        defer { tempo.fine() }
        let id = try await salva()
        attivita = nil
        if let elemento = archivio.daCompletare.first(where: { $0.id == id }) {
            withAnimation { passo = .conferma(elemento) }
            annuncia("Documento salvato. Controlla i dati.")
        }
    }

    private func segnala(_ testo: String) {
        problema = testo
        annuncia("Documento non aggiunto. \(testo)")
    }

    private func annuncia(_ testo: String) {
        var annuncio = AttributedString(testo)
        // Altrimenti VoiceOver lo interrompe per leggere la schermata che cambia.
        annuncio.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(annuncio).post()
    }
}

private extension AggiungiView.Attivita {
    var testo: String {
        switch self {
        case .lettura: "Leggo il documento…"
        case .salvataggio: "Salvo il documento…"
        }
    }
}

/// Chiede a iOS qualche secondo in più per finire un salvataggio quando l'app non è più in primo piano.
@MainActor
private final class TempoInBackground {
    private var id = UIBackgroundTaskIdentifier.invalid

    init() {
        id = UIApplication.shared.beginBackgroundTask(withName: "Salvataggio") { [weak self] in
            self?.fine()
        }
    }

    func fine() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}
