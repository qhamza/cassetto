import ImageIO
import PDFKit
import SwiftUI

/// L'Originale a tutto schermo, da leggere, ingrandire e condividere.
struct OriginaleView: View {
    private enum Lettura {
        case inCorso
        case riuscita(PDFDocument, daCondividere: URL)
        case fallita
    }

    let originale: Originale
    /// Il nome dell'elemento, anche vuoto.
    let nome: String

    @State private var lettura = Lettura.inCorso
    @Environment(\.dismiss) private var chiudi

    var body: some View {
        NavigationStack {
            contenuto
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.sfondo)
                .navigationTitle(titolo)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Chiudi") { chiudi() }
                    }
                    if case .riuscita(_, let file) = lettura {
                        ToolbarItem(placement: .primaryAction) {
                            ShareLink(item: file) { Label("Condividi", systemImage: "square.and.arrow.up") }
                        }
                    }
                }
        }
        .tint(.accento)
        .task { await leggi() }
    }

    @ViewBuilder
    private var contenuto: some View {
        switch lettura {
        case .inCorso:
            ProgressView()
        case .riuscita(let documento, _):
            PagineView(documento: documento).ignoresSafeArea(edges: .bottom)
        case .fallita:
            ContentUnavailableView(
                "Documento non leggibile", systemImage: "exclamationmark.triangle",
                description: Text("Gli altri dati sono ancora al loro posto.")
            )
        }
    }

    private var titolo: String {
        let pulito = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        return pulito.isEmpty ? "Documento" : pulito
    }

    private func leggi() async {
        let documento: PDFDocument?
        switch originale.formato {
        case .pdf:
            documento = PDFDocument(url: originale.file)
        case .immagine:
            // Lo stesso visore vale per tutti: qui il PDF serve solo a mostrare le immagini.
            documento = PDFDocument()
            for immagine in await originale.immagini() {
                guard let pagina = PDFPage(image: immagine) else { continue }
                documento?.insert(pagina, at: documento?.pageCount ?? 0)
            }
        }
        if let documento, documento.pageCount > 0 {
            lettura = .riuscita(documento, daCondividere: originale.copia(chiamata: titolo) ?? originale.file)
        } else {
            lettura = .fallita
        }
    }
}

private struct PagineView: UIViewRepresentable {
    let documento: PDFDocument

    func makeUIView(context: Context) -> PDFView {
        let vista = PDFView()
        vista.autoScales = true
        vista.backgroundColor = .clear
        vista.document = documento
        return vista
    }

    func updateUIView(_ vista: PDFView, context: Context) {}
}

/// La prima pagina in piccolo. È solo un aiuto visivo: VoiceOver la salta.
struct MiniaturaView: View {
    let originale: Originale
    let larghezza: CGFloat
    let altezza: CGFloat

    @State private var immagine: UIImage?

    var body: some View {
        ZStack {
            Color.white
            if let immagine {
                Image(uiImage: immagine).resizable().scaledToFill()
            } else {
                Image(systemName: "doc").foregroundStyle(Color.testoSecondario)
            }
        }
        .frame(width: larghezza, height: altezza)
        .clipShape(.rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Color.bordo) }
        .accessibilityHidden(true)
        .task(id: originale) { immagine = await originale.miniatura() }
    }
}

private extension Originale {
    @concurrent
    func miniatura() async -> UIImage? {
        let lato = 360
        switch formato {
        case .pdf:
            return PDFDocument(url: file)?.page(at: 0)?
                .thumbnail(of: CGSize(width: lato, height: lato), for: .cropBox)
        case .immagine:
            return CGImageSourceCreateWithURL(file as CFURL, nil)?.ridotta(a: lato).map { UIImage(cgImage: $0) }
        }
    }

    /// Le pagine di un'immagine, abbastanza grandi da leggerle ingrandite ma non di più, per non esaurire la memoria.
    @concurrent
    func immagini() async -> [UIImage] {
        guard let origine = CGImageSourceCreateWithURL(file as CFURL, nil) else { return [] }
        guard pagine > 1 else { return origine.ridotta(a: 3000).map { [UIImage(cgImage: $0)] } ?? [] }
        return (0..<pagine).compactMap { pagina in
            origine.ridotta(a: 1600, pagina: pagina).map { UIImage(cgImage: $0) }
        }
    }

    /// Una copia con un nome comprensibile per chi la riceve: nell'Archivio i file hanno solo un identificativo.
    /// Resta nella cartella temporanea fino alla prossima apertura, perché la condivisione può finire più tardi.
    func copia(chiamata nome: String) -> URL? {
        let cartella = URL.temporaryDirectory.appending(path: "Condivisi")
        let nomeFile = nome.replacing("/", with: "-").replacing(":", with: "-")
        let copia = cartella.appending(path: "\(nomeFile).\(file.pathExtension)")
        do {
            try? FileManager.default.removeItem(at: cartella)
            try FileManager.default.createDirectory(at: cartella, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: file, to: copia)
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.complete], ofItemAtPath: copia.path(percentEncoded: false)
            )
            return copia
        } catch {
            return nil
        }
    }
}
