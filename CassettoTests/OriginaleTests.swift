import Foundation
import ImageIO
import PDFKit
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import Cassetto

@MainActor
struct OriginaleTests {
    let prova = ArchivioDiProva()

    /// Tutto ciò che l'Archivio tiene su disco.
    private var file: Set<String> {
        get throws { Set(try FileManager.default.subpathsOfDirectory(atPath: prova.cartella.path(percentEncoded: false))) }
    }

    @Test func unPDFRestaBytePerByteComera() async throws {
        let dati = DocumentiInventati.pdf(pagine: 3)
        try await prova.apri().aggiungi(dati)

        let originale = try #require(try prova.apri().daCompletare.first?.originale)
        #expect(try Data(contentsOf: originale.file) == dati)
        #expect(originale.formato == .pdf)
        #expect(originale.pagine == 3)
    }

    @Test func unImmagineRestaBytePerByteComera() async throws {
        let pagina = DocumentiInventati.pagina(1)
        for dati in [try #require(pagina.pngData()), try #require(pagina.jpegData(compressionQuality: 0.8))] {
            let archivio = try prova.apri()
            let id = try await archivio.aggiungi(dati)
            let originale = try #require(archivio.daCompletare.first { $0.id == id }?.originale)
            #expect(try Data(contentsOf: originale.file) == dati)
            #expect(originale.formato == .immagine)
            #expect(originale.pagine == 1)
        }
    }

    @Test func unTIFFConservaTutteLePagine() async throws {
        let dati = NSMutableData()
        let tiff = try #require(CGImageDestinationCreateWithData(dati, UTType.tiff.identifier as CFString, 2, nil))
        for numero in 1...2 {
            CGImageDestinationAddImage(tiff, try #require(DocumentiInventati.pagina(numero).cgImage), nil)
        }
        try #require(CGImageDestinationFinalize(tiff))

        let archivio = try prova.apri()
        try await archivio.aggiungi(dati as Data)
        let originale = try #require(archivio.daCompletare.first?.originale)
        #expect(originale.formato == .immagine)
        #expect(originale.pagine == 2)
        #expect(try Data(contentsOf: originale.file) == dati as Data)
    }

    @Test func unImmagineArrivataAMetaNonSiAggiunge() async throws {
        let archivio = try prova.apri()
        let prima = try file
        let pagina = DocumentiInventati.pagina(1)
        for dati in [try #require(pagina.jpegData(compressionQuality: 0.8)), try #require(pagina.pngData())] {
            let meta = Data(dati.prefix(dati.count / 2))
            await #expect(throws: OriginaleNonValido.illeggibile) { try await archivio.aggiungi(meta) }
        }
        #expect(archivio.daCompletare.isEmpty)
        #expect(try file == prima)
    }

    @Test func unaScansioneDiPiuPagineDiventaUnSoloPDF() async throws {
        // Forme diverse, per riconoscere l'ordine delle pagine.
        let lati = [CGSize(width: 300, height: 600), CGSize(width: 600, height: 300), CGSize(width: 400, height: 400)]
        try await prova.apri().aggiungi(Scansione(pagine: 3) { DocumentiInventati.pagina($0 + 1, lati: lati[$0]) })

        let originale = try #require(try prova.apri().daCompletare.first?.originale)
        #expect(originale.formato == .pdf)
        #expect(originale.pagine == 3)
        let pdf = try #require(PDFDocument(url: originale.file))
        let pagine = (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.bounds(for: .mediaBox) }
        #expect(pagine.map { ($0.width / $0.height * 10).rounded() } == [5, 20, 10])
    }

    @Test func leScansioniLungheConservanoTutteLePagine() async throws {
        let archivio = try prova.apri()
        try await archivio.aggiungi(Scansione(pagine: 40) { DocumentiInventati.pagina($0 + 1) })
        let originale = try #require(archivio.daCompletare.first?.originale)
        #expect(PDFDocument(url: originale.file)?.pageCount == 40)
    }

    private static let fileNonValidi: [(Data, OriginaleNonValido)] = [
        (Data(), .illeggibile),
        (Data("%PDF-1.7 e poi più nulla".utf8), .illeggibile),
        // Un PNG interrotto prima dei pixel.
        (Data((DocumentiInventati.pagina(1).pngData() ?? Data()).prefix(50)), .illeggibile),
        (Data("Solo testo".utf8), .nonSupportato),
        (Data([0x50, 0x4B, 0x03, 0x04, 0x14, 0x00]), .nonSupportato),
    ]

    @Test(arguments: 0..<5)
    func unFileNonValidoNonAggiungeNulla(indice: Int) async throws {
        let (dati, atteso) = Self.fileNonValidi[indice]
        let archivio = try prova.apri()
        let prima = try file
        await #expect(throws: atteso) { try await archivio.aggiungi(dati) }
        #expect(archivio.daCompletare.isEmpty)
        #expect(try prova.apri().daCompletare.isEmpty)
        #expect(try file == prima)
    }

    @Test func unPDFConPasswordNonSiAggiunge() async throws {
        let archivio = try prova.apri()
        let prima = try file
        await #expect(throws: OriginaleNonValido.protettoDaPassword) {
            try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1, password: "segreta"))
        }
        #expect(archivio.daCompletare.isEmpty)
        #expect(try file == prima)
    }

    @Test func unaScansioneSenzaPagineNonAggiungeNulla() async throws {
        let archivio = try prova.apri()
        await #expect(throws: OriginaleNonValido.illeggibile) {
            try await archivio.aggiungi(Scansione(pagine: 0) { _ in UIImage() })
        }
        #expect(archivio.daCompletare.isEmpty)
    }

    @Test func unaScansioneInterrottaNonLasciaFile() async throws {
        let archivio = try prova.apri()
        let prima = try file
        await #expect(throws: OriginaleNonValido.illeggibile) {
            try await archivio.aggiungi(Scansione(pagine: 2) { $0 == 0 ? DocumentiInventati.pagina(1) : UIImage() })
        }
        #expect(archivio.daCompletare.isEmpty)
        #expect(try file == prima)
    }

    @Test func seIlFileNonSiPuoScrivereNonRestaUnElementoSenzaOriginale() async throws {
        let archivio = try prova.apri()
        let id = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        let cartella = try #require(archivio.daCompletare.first?.originale).file.deletingLastPathComponent()
            .path(percentEncoded: false)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: cartella)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: cartella) }

        await #expect(throws: (any Error).self) {
            try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        }
        await #expect(throws: (any Error).self) {
            try await archivio.aggiungi(Scansione(pagine: 1) { _ in DocumentiInventati.pagina(1) })
        }
        #expect(archivio.daCompletare.map(\.id) == [id])
        #expect(try prova.apri().daCompletare.map(\.id) == [id])
    }

    @Test func allAvvioSiTolgonoSoloIFileSenzaElemento() async throws {
        let archivio = try prova.apri()
        let daCompletare = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        let confermata = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 2))
        try archivio.conferma(confermata, con: .prova())

        // Come se l'app fosse stata chiusa dopo aver scritto il file e prima di salvare l'elemento.
        let originale = try #require(archivio.daCompletare.first?.originale)
        let orfano = originale.file.deletingLastPathComponent().appending(path: "orfano.pdf")
        try DocumentiInventati.pdf(pagine: 1).write(to: orfano)

        let riaperto = try prova.apri()
        #expect(!FileManager.default.fileExists(atPath: orfano.path(percentEncoded: false)))
        for file in [
            try #require(riaperto.daCompletare.first { $0.id == daCompletare }?.originale?.file),
            try #require(riaperto.bolletta(confermata)?.originale?.file),
        ] {
            #expect(PDFDocument(url: file) != nil)
        }
    }
}
