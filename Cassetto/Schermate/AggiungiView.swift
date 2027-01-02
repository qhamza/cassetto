import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Le strade per aggiungere una Bolletta. Ciò che arriva si salva subito; i dati si confermano dopo, qui o più tardi.
struct AggiungiView: View {
    private enum Passo {
        case scelta, aMano
        case conferma(DaCompletare)
    }

    let archivio: Archivio

    @State private var passo: Passo
    @State private var inCorso = false
    @State private var scanner = false
    @State private var esitoScansione: Result<Scansione, any Error>?
    @State private var libreria = false
    @State private var foto: PhotosPickerItem?
    @State private var selettoreFile = false
    @State private var fotocameraNegata = false
    /// Perché il documento non è stato aggiunto.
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
        conAvvisi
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

    private var conAvvisi: some View {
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
            .alert(
                "Documento non aggiunto",
                isPresented: Binding { problema != nil } set: { if !$0 { problema = nil } },
                presenting: problema
            ) { _ in
                Button("OK") {}
            } message: {
                Text($0)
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
                pulsanteScansiona
                strada("Scegli una foto", "Dalla libreria", simbolo: "photo", azione: scegliFoto)
                strada("Importa un file", "PDF o immagine", simbolo: "doc", azione: scegliFile)
                strada("Inserisci a mano", "Una bolletta senza documento", simbolo: "pencil") {
                    withAnimation { passo = .aMano }
                }
            }
            .padding(20)
        }
        .background(.white)
        .foregroundStyle(Color.testo)
        .disabled(inCorso)
        .interactiveDismissDisabled(inCorso)
        .overlay {
            if inCorso {
                ProgressView("Salvo il documento…")
                    .padding(24)
                    .background(.white, in: .rect(cornerRadius: 18))
                    .shadow(color: .testo.opacity(0.16), radius: 12, y: 6)
            }
        }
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
        Task {
            switch await Fotocamera.verifica() {
            case .pronta: scanner = true
            case .negata: fotocameraNegata = true
            case .assente: problema = "Questo dispositivo non può scansionare. Scegli una foto o importa un file."
            }
        }
    }

    /// Si aspetta che lo scanner sia chiuso: un avviso mostrato prima andrebbe perso.
    private func scansioneFinita() {
        guard let esito = esitoScansione else { return }
        esitoScansione = nil
        aggiungi { try await archivio.aggiungi(esito.get()) }
    }

    private func scegliFoto() {
        libreria = true
    }

    private func fotoScelta() {
        guard let scelta = foto else { return }
        // Così si può riscegliere la stessa foto.
        foto = nil
        aggiungi {
            guard let dati = try await scelta.loadTransferable(type: Data.self) else {
                throw OriginaleNonValido.illeggibile
            }
            return try await archivio.aggiungi(dati)
        }
    }

    private func scegliFile() {
        #if DEBUG
        if let file = ArriviDiProva.file { return fileScelto(.success(file)) }
        #endif
        selettoreFile = true
    }

    private func fileScelto(_ esito: Result<URL, any Error>) {
        aggiungi { try await archivio.aggiungi(Self.leggi(esito.get())) }
    }

    /// Un file scelto in File è fuori dall'app: si può leggere solo tra questi due avvisi al sistema,
    /// e il coordinatore lo scarica se è ancora su un servizio remoto.
    @concurrent
    private static func leggi(_ file: URL) async throws -> Data {
        let protetto = file.startAccessingSecurityScopedResource()
        defer { if protetto { file.stopAccessingSecurityScopedResource() } }

        var errore: NSError?
        var lettura: Result<Data, any Error>?
        NSFileCoordinator().coordinate(readingItemAt: file, error: &errore) { url in
            lettura = Result { try Data(contentsOf: url) }
        }
        if let errore { throw errore }
        guard let lettura else { throw CocoaError(.fileReadUnknown) }
        return try lettura.get()
    }

    private func aggiungi(_ salva: @escaping @MainActor () async throws -> DaCompletare.ID) {
        inCorso = true
        Task {
            defer { inCorso = false }
            do {
                let id = try await salva()
                if let elemento = archivio.daCompletare.first(where: { $0.id == id }) {
                    withAnimation { passo = .conferma(elemento) }
                }
            } catch let errore as OriginaleNonValido {
                problema = errore.messaggio
            } catch {
                problema = "Non sono riuscito a leggere o salvare il documento. Riprova."
            }
        }
    }
}
