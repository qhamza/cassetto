import Foundation
import Testing
@testable import Cassetto

@MainActor
struct PagamentoTests {
    let prova = ArchivioDiProva()

    @Test func segnarePagataToglieLaRataDallaListaMaNonDallArchivio() throws {
        let archivio = try prova.apri()
        let pagata = try archivio.salva(.prova("Acque Nord", "64,20"))
        try archivio.salva(.prova("Energia Viva", "92,40"))
        let rata = try #require(archivio.bolletta(pagata)?.rate.first)

        prova.adesso = Giorno(2027, 1, 9).istante(in: prova.calendario)
        try archivio.segnaPagata(rata.id)

        #expect(archivio.daPagare.gruppi.flatMap(\.righe).map(\.fornitore) == ["Energia Viva"])
        #expect(archivio.daPagare.totale == Decimal(string: "92.40"))
        for letto in [archivio, try prova.apri()] {
            let bolletta = try #require(letto.bolletta(pagata))
            #expect(bolletta.rate.first?.pagataIl == Giorno(2027, 1, 9))
            #expect(bolletta.modificataIl == prova.adesso)
        }
    }

    @Test func annullareRiportaLaRataComEra() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova(scadenza: Giorno(2027, 1, 5)))
        let prima = archivio.daPagare
        let rata = try #require(archivio.bolletta(id)?.rate.first)

        try archivio.segnaPagata(rata.id)
        try archivio.annullaPagamento(rata.id)

        #expect(archivio.daPagare == prima)
        #expect(archivio.bolletta(id)?.rate == [rata])
        #expect(try prova.apri().daPagare == prima)
    }

    @Test func segnarePagataDueVolteConservaLaPrimaData() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova())
        let rata = try #require(archivio.bolletta(id)?.rate.first)
        try archivio.segnaPagata(rata.id)
        prova.adesso = Giorno(2027, 1, 20).istante(in: prova.calendario)
        try archivio.segnaPagata(rata.id)
        #expect(archivio.bolletta(id)?.rate.first?.pagataIl == Giorno(2027, 1, 8))
    }
}
