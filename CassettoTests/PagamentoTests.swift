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

    @Test func siRegistraUnPagamentoPassatoConIlMetodo() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova())
        let rata = try #require(archivio.bolletta(id)?.rate.first)
        let pagamento = Pagamento(data: Giorno(2027, 1, 3), metodo: .bonifico)
        try archivio.registra(pagamento, per: rata.id)

        for letto in [archivio, try prova.apri()] {
            #expect(letto.bolletta(id)?.rate.first?.pagamento == pagamento)
            #expect(letto.daPagare.gruppi.isEmpty)
        }

        // Si può correggere, anche togliendo il metodo.
        try archivio.registra(Pagamento(data: Giorno(2027, 1, 4)), per: rata.id)
        #expect(try prova.apri().bolletta(id)?.rate.first?.pagamento == Pagamento(data: Giorno(2027, 1, 4)))
    }

    @Test func unPagamentoFuturoNonSiRegistra() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova())
        let rata = try #require(archivio.bolletta(id)?.rate.first)
        #expect(throws: DataDiPagamentoFutura.self) {
            try archivio.registra(Pagamento(data: Giorno(2027, 1, 9)), per: rata.id)
        }
        #expect(archivio.bolletta(id)?.rate == [rata])
    }

    @Test func riportataANonPagataGiorniDopoTornaNelGruppoGiusto() throws {
        let id = try prova.apri().salva(.aRate([("120", Giorno(2027, 1, 15)), ("120", Giorno(2027, 4, 15))]))
        let rata = try #require(try prova.apri().bolletta(id)?.rate.first)
        try prova.apri().registra(Pagamento(data: Giorno(2027, 1, 8), metodo: .carta), per: rata.id)

        prova.adesso = Giorno(2027, 1, 20).istante(in: prova.calendario)
        let archivio = try prova.apri()
        #expect(archivio.daPagare.gruppi.map(\.urgenza) == [.piuAvanti])
        try archivio.annullaPagamento(rata.id)

        for letto in [archivio, try prova.apri()] {
            #expect(letto.daPagare.gruppi.map(\.urgenza) == [.scadute, .piuAvanti])
            // Senza data né metodo, come prima del pagamento.
            #expect(letto.daPagare.gruppi.first?.righe.map(\.rata) == [rata])
        }
    }
}
