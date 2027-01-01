import Foundation
import Testing
@testable import Cassetto

@MainActor
struct AddebitoAutomaticoTests {
    /// Oggi è l'8 gennaio 2027.
    let prova = ArchivioDiProva()

    private func riga(_ archivio: Archivio) throws -> DaPagare.Riga {
        try #require(archivio.daPagare.gruppi.flatMap(\.righe).first)
    }

    @Test func dallaScadenzaInPoiChiedeConferma() throws {
        let archivio = try prova.apri()
        try archivio.salva(.aRate([("29,90", Giorno(2027, 1, 9))], fornitore: "Fibra Casa", addebitoAutomatico: true))
        #expect(try riga(archivio).addebitoAutomatico)
        #expect(try !riga(archivio).chiedeConferma)

        prova.adesso = Giorno(2027, 1, 9).istante(in: prova.calendario)
        archivio.aggiornaOggi()
        #expect(try riga(archivio).chiedeConferma)
        #expect(archivio.daPagare.gruppi.map(\.urgenza) == [.prossimi7Giorni])
    }

    @Test func nonDiventaMaiPagataDaSola() throws {
        let id = try prova.apri().salva(
            .aRate([("29,90", Giorno(2027, 1, 9))], fornitore: "Fibra Casa", addebitoAutomatico: true)
        )
        prova.adesso = Giorno(2027, 6, 1).istante(in: prova.calendario)
        let archivio = try prova.apri()
        #expect(archivio.bolletta(id)?.pagata == false)
        #expect(archivio.daPagare.gruppi.map(\.urgenza) == [.scadute])
        #expect(try riga(archivio).chiedeConferma)

        try archivio.segnaPagata(try riga(archivio).id)
        let bolletta = try #require(archivio.bolletta(id))
        #expect(bolletta.pagata)
        #expect(!bolletta.chiedeConferma(bolletta.rate[0], al: archivio.oggi))
        #expect(archivio.daPagare.gruppi.isEmpty)
    }

    @Test func senzaAddebitoAutomaticoNonChiedeNulla() throws {
        let archivio = try prova.apri()
        try archivio.salva(.prova(scadenza: Giorno(2027, 1, 5)))
        #expect(try !riga(archivio).addebitoAutomatico)
        #expect(try !riga(archivio).chiedeConferma)
    }

    @Test func siPuoAttivareInSeguito() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova())
        var modulo = try #require(archivio.modulo(di: id))
        #expect(!modulo.addebitoAutomatico)
        modulo.addebitoAutomatico = true
        try archivio.modifica(id, con: modulo)
        for letto in [archivio, try prova.apri()] {
            #expect(letto.bolletta(id)?.addebitoAutomatico == true)
            #expect(letto.modulo(di: id)?.addebitoAutomatico == true)
        }
    }
}
