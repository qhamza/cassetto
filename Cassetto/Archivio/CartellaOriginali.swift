import Foundation
import ImageIO
import PDFKit
import UIKit
import UniformTypeIdentifiers

/// I file degli Originali, separati dal database. Ogni file porta l'identificativo del suo elemento.
///
/// La protezione è completa: a telefono bloccato i file non si leggono. Solo durante la scrittura è meno stretta,
/// così un salvataggio già iniziato finisce anche se il telefono si blocca.
struct CartellaOriginali: Sendable {
    private let cartella: URL

    init(in memoria: URL) throws {
        cartella = memoria.appending(path: "Originali")
        try FileManager.default.createDirectory(
            at: cartella, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.complete]
        )
    }

    /// Nel database c'è solo il nome: il percorso dell'app può cambiare a ogni installazione.
    func originale(chiamato nome: String, pagine: Int) -> Originale {
        Originale(file: cartella.appending(path: nome), pagine: pagine)
    }

    /// Conserva un PDF o un'immagine senza cambiarne un byte. Se non è valido lancia `OriginaleNonValido`.
    @concurrent
    func conserva(_ dati: Data, per id: UUID) async throws -> Originale {
        let esame = try Self.esamina(dati)
        let originale = originale(chiamato: "\(id.uuidString).\(esame.estensione)", pagine: esame.pagine)
        try dati.write(to: originale.file, options: [.atomic, .completeFileProtectionUnlessOpen])
        Self.proteggi(originale.file)
        return originale
    }

    /// Riunisce le pagine di una scansione in un solo PDF.
    @MainActor
    func conserva(_ scansione: Scansione, per id: UUID) async throws -> Originale {
        guard scansione.pagine > 0 else { throw OriginaleNonValido.illeggibile }
        let originale = originale(chiamato: "\(id.uuidString).\(Originale.estensionePDF)", pagine: scansione.pagine)
        do {
            try await scrivi(scansione, in: originale.file)
        } catch {
            elimina(originale)
            throw error
        }
        Self.proteggi(originale.file)
        return originale
    }

    @MainActor
    private func scrivi(_ scansione: Scansione, in file: URL) async throws {
        let pdf = try PDFInCorso(file: file)
        for indice in 0..<scansione.pagine {
            try await pdf.aggiungi(scansione.pagina(indice))
        }
        try await pdf.chiudi()
        // A telefono bloccato il file appena chiuso non si può rileggere: bastano gli errori di scrittura.
        if UIApplication.shared.isProtectedDataAvailable, PDFDocument(url: file)?.pageCount != scansione.pagine {
            throw CocoaError(.fileWriteUnknown)
        }
    }

    func elimina(_ originale: Originale) {
        try? FileManager.default.removeItem(at: originale.file)
    }

    /// Toglie i file rimasti senza elemento, se l'app è stata chiusa prima di salvare il database,
    /// e completa la protezione di quelli scritti a telefono bloccato.
    func riordina(conservando nomi: Set<String>) {
        let trovati = try? FileManager.default.contentsOfDirectory(at: cartella, includingPropertiesForKeys: nil)
        for file in trovati ?? [] {
            if nomi.contains(file.lastPathComponent) {
                Self.proteggi(file)
            } else {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    /// A telefono bloccato non riesce: il file resta protetto un po' meno fino al prossimo avvio, ma non va perso.
    private static func proteggi(_ file: URL) {
        try? FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.complete], ofItemAtPath: file.path(percentEncoded: false)
        )
    }

    /// Riconosce il tipo dal contenuto, non dal nome, e prova ad aprirlo davvero.
    private static func esamina(_ dati: Data) throws -> (estensione: String, pagine: Int) {
        guard !dati.isEmpty else { throw OriginaleNonValido.illeggibile }

        // L'intestazione di un PDF può essere preceduta da qualche byte estraneo.
        if dati.prefix(1024).range(of: Data("%PDF-".utf8)) != nil {
            guard let pdf = PDFDocument(data: dati) else { throw OriginaleNonValido.illeggibile }
            guard !pdf.isLocked else { throw OriginaleNonValido.protettoDaPassword }
            guard pdf.page(at: 0) != nil else { throw OriginaleNonValido.illeggibile }
            return (Originale.estensionePDF, pdf.pageCount)
        }

        guard let immagine = CGImageSourceCreateWithData(dati as CFData, nil),
              let tipo = CGImageSourceGetType(immagine),
              let formato = UTType(tipo as String),
              let estensione = formato.preferredFilenameExtension
        else { throw OriginaleNonValido.nonSupportato }
        guard completa(dati, formato), !immagine.interrotta, immagine.ridotta(a: 64) != nil else {
            throw OriginaleNonValido.illeggibile
        }
        return (estensione, immagine.pagine)
    }

    /// ImageIO mostra anche una foto arrivata a metà, con il resto grigio: si controlla che ci sia la fine.
    private static func completa(_ dati: Data, _ formato: UTType) -> Bool {
        switch formato {
        case .jpeg:
            guard let inizio = inizioDeiPixelJPEG(dati) else { return false }
            return dati.range(of: Data([0xFF, 0xD9]), in: inizio..<dati.endIndex) != nil
        case .png:
            return dati.range(of: Data("IEND".utf8), options: .backwards) != nil
        default:
            return true
        }
    }

    /// Dove finiscono i metadati, che possono contenere una miniatura con una fine tutta sua.
    /// `nil` se il file si interrompe prima.
    private static func inizioDeiPixelJPEG(_ dati: Data) -> Data.Index? {
        var posizione = dati.startIndex + 2
        while posizione + 4 <= dati.endIndex {
            // Se la struttura non è quella attesa, si cerca la fine da qui in poi.
            guard dati[posizione] == 0xFF else { return posizione }
            switch dati[posizione + 1] {
            case 0xDA: return posizione
            case 0xFF: posizione += 1
            case 0x01, 0xD0...0xD7: posizione += 2
            default: posizione += 2 + Int(dati[posizione + 2]) * 256 + Int(dati[posizione + 3])
            }
        }
        return nil
    }
}

/// Un PDF scritto su disco una pagina alla volta.
private actor PDFInCorso {
    private let uscita: Uscita
    private let contesto: CGContext

    init(file: URL) throws {
        let uscita = try Uscita(file: file)
        var funzioni = CGDataConsumerCallbacks(
            putBytes: { info, byte, quanti in
                guard let info else { return 0 }
                let uscita = Unmanaged<Uscita>.fromOpaque(info).takeUnretainedValue()
                return uscita.scrivi(UnsafeRawBufferPointer(start: byte, count: quanti)) ? quanti : 0
            },
            releaseConsumer: { info in
                if let info { Unmanaged<Uscita>.fromOpaque(info).release() }
            }
        )
        let info = Unmanaged.passRetained(uscita)
        guard let destinazione = CGDataConsumer(info: info.toOpaque(), cbks: &funzioni) else {
            info.release()
            throw CocoaError(.fileWriteUnknown)
        }
        guard let contesto = CGContext(consumer: destinazione, mediaBox: nil, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        self.uscita = uscita
        self.contesto = contesto
    }

    func aggiungi(_ pagina: UIImage) throws {
        try autoreleasepool {
            // Compressa come JPEG entra nel PDF così com'è: altrimenti ogni pagina peserebbe decine di MB.
            guard pagina.size.width > 0, pagina.size.height > 0,
                  let compressa = pagina.jpegData(compressionQuality: 0.85).flatMap(UIImage.init(data:))
            else { throw OriginaleNonValido.illeggibile }

            // Il lato lungo è quello di un foglio A4, in punti.
            let scala = 842 / max(compressa.size.width, compressa.size.height)
            var riquadro = CGRect(
                x: 0, y: 0, width: compressa.size.width * scala, height: compressa.size.height * scala
            )
            contesto.beginPage(mediaBox: &riquadro)
            // UIKit conta dall'alto, i PDF dal basso.
            contesto.translateBy(x: 0, y: riquadro.height)
            contesto.scaleBy(x: 1, y: -1)
            UIGraphicsPushContext(contesto)
            compressa.draw(in: riquadro)
            UIGraphicsPopContext()
            contesto.endPage()
        }
    }

    /// Completa il file. Se una scrittura non è riuscita, per esempio per lo spazio finito, lancia il suo errore.
    func chiudi() throws {
        contesto.closePDF()
        try uscita.chiudi()
    }
}

/// Il file di un `PDFInCorso`. Lo apre l'app e non Core Graphics, che non dà né errori né scelta sulla protezione:
/// così resta scrivibile anche se il telefono si blocca a metà.
private final class Uscita {
    private let file: FileHandle
    private var errore: (any Error)?

    init(file: URL) throws {
        try Data().write(to: file, options: .completeFileProtectionUnlessOpen)
        self.file = try FileHandle(forWritingTo: file)
    }

    func scrivi(_ byte: UnsafeRawBufferPointer) -> Bool {
        guard errore == nil else { return false }
        do {
            try file.write(contentsOf: byte)
            return true
        } catch {
            errore = error
            return false
        }
    }

    func chiudi() throws {
        if let errore { throw errore }
        try file.close()
    }
}

extension CGImageSource {
    /// ImageIO sa già che il file finisce troppo presto o è danneggiato.
    var interrotta: Bool {
        let stato = CGImageSourceGetStatusAtIndex(self, CGImageSourceGetPrimaryImageIndex(self))
        return [.statusUnexpectedEOF, .statusInvalidData, .statusIncomplete].contains(stato)
    }

    /// Un TIFF può contenere più pagine, per esempio un fax. Negli altri formati le immagini in più
    /// sono versioni o fotogrammi della stessa.
    var pagine: Int {
        CGImageSourceGetType(self) as String? == UTType.tiff.identifier ? CGImageSourceGetCount(self) : 1
    }

    /// Una pagina già raddrizzata, con il lato lungo di al massimo `lato` pixel, senza caricarla tutta in memoria.
    func ridotta(a lato: Int, pagina: Int? = nil) -> CGImage? {
        let opzioni: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: lato,
        ]
        return CGImageSourceCreateThumbnailAtIndex(
            self, pagina ?? CGImageSourceGetPrimaryImageIndex(self), opzioni as CFDictionary
        )
    }
}
