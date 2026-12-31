import Foundation
import Testing
@testable import Cassetto

@MainActor
struct DaPagareTests {
    /// Oggi è l'8 gennaio 2027.
    let prova = ArchivioDiProva()

    private func nomi(_ archivio: Archivio) -> [DaPagare.Urgenza: [String]] {
        Dictionary(uniqueKeysWithValues: archivio.daPagare.gruppi.map { ($0.urgenza, $0.righe.map(\.fornitore)) })
    }

    @Test func leRateSonoRaggruppateInOrdineDiScadenza() throws {
        let archivio = try prova.apri()
        try archivio.salva(.prova("Fra 8 giorni", scadenza: Giorno(2027, 1, 16)))
        try archivio.salva(.prova("Fra 7 giorni", scadenza: Giorno(2027, 1, 15)))
        try archivio.salva(.prova("Ieri", scadenza: Giorno(2027, 1, 7)))
        try archivio.salva(.prova("Oggi", scadenza: Giorno(2027, 1, 8)))
        try archivio.salva(.prova("L'anno scorso", scadenza: Giorno(2026, 12, 31)))
        try archivio.salva(.prova("Fra due anni", scadenza: Giorno(2029, 1, 1)))

        #expect(archivio.daPagare.gruppi.map(\.urgenza) == [.scadute, .prossimi7Giorni, .piuAvanti])
        #expect(nomi(archivio) == [
            .scadute: ["L'anno scorso", "Ieri"],
            .prossimi7Giorni: ["Oggi", "Fra 7 giorni"],
            .piuAvanti: ["Fra 8 giorni", "Fra due anni"],
        ])
        #expect(archivio.daPagare.gruppi.flatMap(\.righe).map(\.giorniMancanti) == [-8, -1, 0, 7, 8, 724])
    }

    @Test func iGruppiVuotiNonCompaiono() throws {
        let archivio = try prova.apri()
        #expect(archivio.daPagare == DaPagare())
        try archivio.salva(.prova(scadenza: Giorno(2027, 1, 12)))
        #expect(archivio.daPagare.gruppi.map(\.urgenza) == [.prossimi7Giorni])
    }

    @Test func ilTotaleSommaIlMeseCorrenteEleScaduteDeiMesiPrecedenti() throws {
        let archivio = try prova.apri()
        try archivio.salva(.prova("Mese scorso", "64,20", scadenza: Giorno(2026, 12, 5)))
        try archivio.salva(.prova("Scaduta nel mese", "0,10", scadenza: Giorno(2027, 1, 1)))
        try archivio.salva(.prova("Fine mese", "0,20", scadenza: Giorno(2027, 1, 31)))
        try archivio.salva(.prova("Mese prossimo", "500", scadenza: Giorno(2027, 2, 1)))
        try archivio.salva(.prova("Stesso mese, altro anno", "900", scadenza: Giorno(2028, 1, 10)))
        #expect(archivio.daPagare.totale == Decimal(string: "64.50"))
    }

    @Test func passataLaMezzanotteLaRataDiventaScaduta() throws {
        let archivio = try prova.apri()
        try archivio.salva(.prova(scadenza: Giorno(2027, 1, 8)))
        #expect(archivio.daPagare.gruppi.map(\.urgenza) == [.prossimi7Giorni])

        prova.adesso = Giorno(2027, 1, 9).istante(in: prova.calendario)
        archivio.aggiornaOggi()
        #expect(archivio.oggi == Giorno(2027, 1, 9))
        #expect(archivio.daPagare.gruppi.map(\.urgenza) == [.scadute])
    }

    @Test func oggiSegueIlFusoDelTelefono() throws {
        // Le 23:30 UTC del 7 gennaio sono già l'8 a Roma.
        prova.adesso = Date(timeIntervalSince1970: 1_799_364_600)
        #expect(try prova.apri().oggi == Giorno(2027, 1, 8))
        prova.calendario = ArchivioDiProva.calendario(fuso: "America/New_York")
        #expect(try prova.apri().oggi == Giorno(2027, 1, 7))
    }
}
