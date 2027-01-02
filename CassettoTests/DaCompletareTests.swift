import Foundation
import Testing
@testable import Cassetto

@MainActor
struct DaCompletareTests {
    /// Oggi è l'8 gennaio 2027.
    let prova = ArchivioDiProva()

    @Test func cioCheArrivaSiSalvaSubitoEAspettaLaConferma() async throws {
        let archivio = try prova.apri()
        let id = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 2))

        for letto in [archivio, try prova.apri()] {
            let elemento = try #require(letto.daCompletare.first)
            #expect(letto.daCompletare.count == 1)
            #expect(elemento.id == id)
            #expect(elemento.aggiuntoIl == Giorno(2027, 1, 8))
            #expect(elemento.modulo.fornitore.isEmpty)
            #expect(elemento.originale?.pagine == 2)
            #expect(letto.bolletta(id) == nil)
            #expect(letto.tutteLeBollette.isEmpty)
            #expect(letto.daPagare == DaPagare())
        }
    }

    @Test func iDatiLasciatiAMetaSiRitrovanoComeSonoStatiScritti() async throws {
        let archivio = try prova.apri()
        let id = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        var modulo = ModuloBolletta.prova("Energia ", "12,345", scadenza: Giorno(2027, 1, 5), categoria: .casa)
        modulo.rate.append(ModuloRata(importo: "", scadenza: nil))
        modulo.addebitoAutomatico = true
        modulo.periodo = "Gennaio"
        modulo.numero = "A-17"
        modulo.note = "Da controllare"
        try archivio.completaPiuTardi(id, con: modulo)

        for letto in [archivio, try prova.apri()] {
            #expect(letto.modulo(di: id) == modulo)
            #expect(letto.daCompletare.map(\.id) == [id])
            // Non sono ancora dati confermati: non contano e non si propongono altrove.
            #expect(letto.daPagare == DaPagare())
            #expect(letto.fornitoriSuggeriti(per: "ener").isEmpty)
            #expect(letto.categoriaProposta(perFornitore: "Energia") == nil)
        }
    }

    @Test func conLaConfermaDiventaUnaBollettaConIlSuoOriginale() async throws {
        let archivio = try prova.apri()
        let id = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 2))
        let originale = try #require(archivio.daCompletare.first?.originale)
        try archivio.completaPiuTardi(id, con: .prova("Energia", ""))
        try archivio.conferma(id, con: .prova("Energia Viva", "92,40", categoria: .casa))

        for letto in [archivio, try prova.apri()] {
            #expect(letto.daCompletare.isEmpty)
            let bolletta = try #require(letto.bolletta(id))
            #expect(bolletta.fornitore == "Energia Viva")
            #expect(bolletta.originale?.pagine == 2)
            #expect(bolletta.originale?.file.lastPathComponent == originale.file.lastPathComponent)
            #expect(letto.daPagare.totale == Decimal(string: "92.40"))
            #expect(letto.daPagare.gruppi.flatMap(\.righe).map(\.bolletta) == [id])
            #expect(letto.fornitoriSuggeriti(per: "ener") == ["Energia Viva"])
        }
    }

    @Test func senzaDatiValidiNonSiConferma() async throws {
        let archivio = try prova.apri()
        let id = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        #expect(throws: ModuloNonValido(problemi: [.scadenzaMancante])) {
            try archivio.conferma(id, con: .prova(scadenza: nil))
        }
        #expect(archivio.daCompletare.map(\.id) == [id])
        #expect(archivio.bolletta(id) == nil)
    }

    @Test func soloLaConfermaFaUscireDaCompletare() async throws {
        let archivio = try prova.apri()
        let id = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        #expect(throws: ElementoInesistente.self) { try archivio.modifica(id, con: .prova()) }
        #expect(archivio.daCompletare.map(\.id) == [id])

        // E una Bolletta confermata non torna indietro.
        try archivio.conferma(id, con: .prova())
        #expect(throws: ElementoInesistente.self) { try archivio.completaPiuTardi(id, con: ModuloBolletta()) }
        #expect(throws: ElementoInesistente.self) { try archivio.conferma(id, con: .prova("Acque Nord")) }
        #expect(archivio.bolletta(id)?.fornitore == "Energia Viva")
    }

    @Test func modificareUnaBollettaConservaIlSuoOriginale() async throws {
        let archivio = try prova.apri()
        let id = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        try archivio.conferma(id, con: .prova())
        let originale = archivio.bolletta(id)?.originale
        try archivio.modifica(id, con: .prova("Acque Nord"))
        #expect(originale != nil)
        #expect(archivio.bolletta(id)?.originale == originale)
    }

    @Test func lUltimoArrivatoEIlPrimoDellElenco() async throws {
        let archivio = try prova.apri()
        let primo = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        prova.adesso = Giorno(2027, 1, 9).istante(in: prova.calendario)
        let secondo = try await archivio.aggiungi(DocumentiInventati.pdf(pagine: 1))
        prova.adesso = Giorno(2027, 1, 10).istante(in: prova.calendario)
        try archivio.completaPiuTardi(primo, con: .prova())

        for letto in [archivio, try prova.apri()] {
            #expect(letto.daCompletare.map(\.id) == [secondo, primo])
            #expect(letto.daCompletare.map(\.aggiuntoIl) == [Giorno(2027, 1, 9), Giorno(2027, 1, 8)])
        }
    }
}
