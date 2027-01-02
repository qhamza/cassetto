import Foundation
import ImageIO
import PDFKit
import UIKit
import UniformTypeIdentifiers

/// I file degli Originali, separati dal database. Ogni file porta l'identificativo del suo elemento.
///
/// La protezione è completa: a telefono bloccato i file non si leggono. L'app li usa solo mentre è aperta.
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
        try dati.write(to: originale.file, options: [.atomic, .completeFileProtection])
        return originale
    }

    /// Riunisce le pagine di una scansione in un solo PDF.
    @MainActor
    func conserva(_ scansione: Scansione, per id: UUID) async throws -> Originale {
        guard scansione.pagine > 0 else { throw OriginaleNonValido.illeggibile }
        let originale = originale(chiamato: "\(id.uuidString).\(Originale.estensionePDF)", pagine: scansione.pagine)
        let pdf = try PDFInCorso(file: originale.file)
        var errore: (any Error)?
        do {
            for indice in 0..<scansione.pagine {
                try await pdf.aggiungi(scansione.pagina(indice))
            }
        } catch {
            errore = error
        }
        // Si chiude anche dopo un errore: un PDF rimasto aperto potrebbe riscrivere il file appena tolto.
        let scritte = await pdf.chiudi()
        do {
            if let errore { throw errore }
            // Se lo spazio finisce la scrittura non dà errori: si controlla che le pagine ci siano tutte.
            guard scritte == scansione.pagine else { throw CocoaError(.fileWriteUnknown) }
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.complete],
                ofItemAtPath: originale.file.path(percentEncoded: false)
            )
            return originale
        } catch {
            elimina(originale)
            throw error
        }
    }

    func elimina(_ originale: Originale) {
        try? FileManager.default.removeItem(at: originale.file)
    }

    /// Toglie i file rimasti senza elemento, se l'app è stata chiusa prima di salvare il database.
    func eliminaOrfani(tranne nomi: Set<String>) {
        let file = try? FileManager.default.contentsOfDirectory(at: cartella, includingPropertiesForKeys: nil)
        for orfano in file ?? [] where !nomi.contains(orfano.lastPathComponent) {
            try? FileManager.default.removeItem(at: orfano)
        }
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
              let estensione = UTType(tipo as String)?.preferredFilenameExtension
        else { throw OriginaleNonValido.nonSupportato }
        guard immagine.ridotta(a: 64) != nil else { throw OriginaleNonValido.illeggibile }
        return (estensione, immagine.pagine)
    }
}

/// Un PDF scritto su disco una pagina alla volta.
private actor PDFInCorso {
    private let file: URL
    private let contesto: CGContext

    init(file: URL) throws {
        guard let contesto = CGContext(file as CFURL, mediaBox: nil, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        self.file = file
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

    /// Completa il file e restituisce quante pagine vi si leggono.
    func chiudi() -> Int {
        contesto.closePDF()
        return PDFDocument(url: file)?.pageCount ?? 0
    }
}

extension CGImageSource {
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
