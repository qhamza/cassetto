import SwiftUI

@main
struct CassettoApp: App {
    @State private var apertura = CassettoApp.apriArchivio()

    var body: some Scene {
        WindowGroup {
            Group {
                switch apertura {
                case .success(let archivio):
                    #if DEBUG
                    AttesaDatiInventati(archivio: archivio) { RadiceView(archivio: archivio) }
                    #else
                    RadiceView(archivio: archivio)
                    #endif
                case .failure:
                    ArchivioNonApertoView { apertura = Self.apriArchivio() }
                }
            }
            .tint(.accento)
            .foregroundStyle(Color.testo)
            .environment(\.locale, .italiana)
        }
    }

    @MainActor
    private static func apriArchivio() -> Result<Archivio, any Error> {
        Result {
            #if DEBUG
            if DatiInventati.richiesti { return try DatiInventati.archivio() }
            // I test dell'interfaccia partono da un Archivio vuoto e lo ritrovano riaprendo l'app.
            if let prova = UserDefaults.standard.string(forKey: "archivioDiProva") {
                return try Archivio(memoria: .temporaryDirectory.appending(path: "prova-\(prova)"))
            }
            #endif
            return try Archivio(memoria: .applicationSupportDirectory.appending(path: "Archivio"))
        }
    }
}

/// I dati non si leggono: meglio dirlo che mostrare un Archivio vuoto.
private struct ArchivioNonApertoView: View {
    let riprova: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Archivio non disponibile", systemImage: "exclamationmark.triangle")
        } description: {
            Text("Non riesco ad aprire i tuoi dati. Non disinstallare l'app: li perderesti.")
        } actions: {
            Button("Riprova", action: riprova).buttonStyle(.borderedProminent)
        }
    }
}
