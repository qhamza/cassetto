import Foundation
import Testing
@testable import Cassetto

@MainActor
struct ModificaTests {
    let prova = ArchivioDiProva()

    @Test func ilModuloDiUnaBollettaRiportaISuoiDati() throws {
        let archivio = try prova.apri()
        var modulo = ModuloBolletta.prova("Energia Viva", "1.234,5", categoria: .auto)
        modulo.note = "Contatore nuovo"
        let id = try archivio.salva(modulo)

        let letto = try #require(archivio.modulo(di: id))
        #expect(letto.rate.map(\.importo) == ["1234,50"])
        #expect(letto.rate.map(\.scadenza) == [Giorno(2027, 1, 12)])
        modulo.rate = letto.rate
        #expect(letto == modulo)
        #expect(archivio.modulo(di: UUID()) == nil)
    }

    @Test func modificareConservaIdentificativiEPagamento() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova("Energia Viva", "92,40", categoria: .casa))
        let rata = try #require(archivio.bolletta(id)?.rate.first)
        try archivio.segnaPagata(rata.id)

        prova.adesso = Giorno(2027, 1, 10).istante(in: prova.calendario)
        var modulo = try #require(archivio.modulo(di: id))
        modulo.fornitore = "Acque Nord"
        modulo.categoria = nil
        modulo.rate[0].importo = "10"
        modulo.rate[0].scadenza = Giorno(2027, 2, 3)
        modulo.periodo = "Gennaio"
        try archivio.modifica(id, con: modulo)

        let bolletta = try #require(try prova.apri().bolletta(id))
        #expect(bolletta.fornitore == "Acque Nord")
        #expect(bolletta.categoria == nil)
        #expect(bolletta.periodo == "Gennaio")
        #expect(bolletta.modificataIl == prova.adesso)
        #expect(bolletta.rate == [
            Rata(
                id: rata.id, importo: 10, scadenza: Giorno(2027, 2, 3), pagamento: Pagamento(data: Giorno(2027, 1, 8))
            ),
        ])
    }

    @Test func unaModificaNonValidaNonCambiaNulla() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova())
        let prima = archivio.bolletta(id)
        #expect(throws: ModuloNonValido(problemi: [.importoMancante])) {
            try archivio.modifica(id, con: .prova("Acque Nord", ""))
        }
        #expect(archivio.bolletta(id) == prima)
        #expect(try prova.apri().bolletta(id) == prima)
    }
}
