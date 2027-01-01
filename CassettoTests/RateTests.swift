import Foundation
import Testing
@testable import Cassetto

@MainActor
struct RateTests {
    /// Oggi è l'8 gennaio 2027.
    let prova = ArchivioDiProva()

    private let treRate = ModuloBolletta.aRate([
        ("120", Giorno(2027, 1, 15)), ("110,50", Giorno(2027, 4, 15)), ("100", Giorno(2027, 7, 15)),
    ])

    @Test func ogniRataCompareSeparatamenteConIlSuoNumero() throws {
        let archivio = try prova.apri()
        try archivio.salva(treRate)

        for letto in [archivio, try prova.apri()] {
            let righe = letto.daPagare.gruppi.flatMap(\.righe)
            #expect(letto.daPagare.gruppi.map(\.urgenza) == [.prossimi7Giorni, .piuAvanti])
            #expect(righe.map(\.fornitore) == ["Condominio", "Condominio", "Condominio"])
            #expect(righe.map(\.numero) == [1, 2, 3])
            #expect(righe.map(\.totaleRate) == [3, 3, 3])
            #expect(righe.map(\.rata.importo) == [120, Decimal(string: "110.50")!, 100])
            #expect(letto.daPagare.totale == 120)
        }
    }

    @Test func leRateSonoNumerateInOrdineDiScadenza() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.aRate([("2", Giorno(2027, 4, 15)), ("1", Giorno(2027, 1, 15))]))
        #expect(archivio.bolletta(id)?.rate.map(\.importo) == [1, 2])
    }

    @Test func laBollettaEPagataSoloConTutteLeRate() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(treRate)
        let rate = try #require(archivio.bolletta(id)?.rate)

        try archivio.segnaPagata(rate[1].id)
        #expect(archivio.bolletta(id)?.pagata == false)
        #expect(archivio.bolletta(id)?.prossimaRata?.id == rate[0].id)
        // Le altre conservano il loro numero.
        #expect(archivio.daPagare.gruppi.flatMap(\.righe).map(\.numero) == [1, 3])

        try archivio.segnaPagata(rate[0].id)
        #expect(archivio.bolletta(id)?.pagata == false)
        try archivio.segnaPagata(rate[2].id)
        #expect(archivio.bolletta(id)?.pagata == true)
        #expect(archivio.daPagare.gruppi.isEmpty)
        #expect(try prova.apri().bolletta(id)?.pagata == true)
    }

    @Test func leRateSiAggiungonoESiTolgonoSenzaPerdereIPagamenti() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova("Condominio", "360", scadenza: Giorno(2027, 1, 15)))
        let prima = try #require(archivio.bolletta(id)?.rate.first)
        try archivio.segnaPagata(prima.id)

        var modulo = try #require(archivio.modulo(di: id))
        modulo.rate[0].importo = "180"
        modulo.rate.append(ModuloRata(importo: "100", scadenza: Giorno(2027, 2, 15)))
        modulo.rate.append(ModuloRata(importo: "80", scadenza: Giorno(2027, 3, 15)))
        try archivio.modifica(id, con: modulo)
        let divisa = try #require(archivio.bolletta(id))
        #expect(divisa.rate.map(\.importo) == [180, 100, 80])
        #expect(divisa.rate.map(\.pagataIl) == [Giorno(2027, 1, 8), nil, nil])
        #expect(divisa.rate.first?.id == prima.id)
        #expect(!divisa.pagata)

        modulo = try #require(archivio.modulo(di: id))
        modulo.rate.remove(at: 1)
        try archivio.modifica(id, con: modulo)
        for letto in [archivio, try prova.apri()] {
            #expect(letto.bolletta(id)?.rate == [divisa.rate[0], divisa.rate[2]])
            #expect(letto.daPagare.gruppi.flatMap(\.righe).map(\.id) == [divisa.rate[2].id])
        }
    }

    @Test func ilModuloSommaLeRateSoloSeGliImportiSonoLeggibili() {
        var modulo = treRate
        #expect(modulo.totale == Decimal(string: "330.50"))
        modulo.rate[1].importo = ""
        #expect(modulo.totale == nil)
    }

    @Test func ogniRataRichiedeImportoEScadenza() throws {
        let archivio = try prova.apri()
        var modulo = treRate
        modulo.rate[1].importo = "boh"
        modulo.rate[2].scadenza = nil

        #expect(throws: ModuloNonValido(problemi: [.importoNonValido, .scadenzaMancante])) {
            try archivio.salva(modulo)
        }
        #expect(modulo.rate.map(\.problemi) == [[], [.importoNonValido], [.scadenzaMancante]])
        #expect(archivio.tutteLeBollette.isEmpty)

        modulo.rate = []
        #expect(throws: ModuloNonValido(problemi: [.importoMancante, .scadenzaMancante])) {
            try archivio.salva(modulo)
        }
    }

    @Test func lArchivioElencaAncheLeBollettePagate() throws {
        let archivio = try prova.apri()
        #expect(archivio.tutteLeBollette.isEmpty)
        let vecchia = try archivio.salva(.prova("Acque Nord", scadenza: Giorno(2026, 12, 1)))
        try archivio.salva(.prova("Fibra Casa", scadenza: Giorno(2027, 2, 1)))
        try archivio.salva(treRate)
        try archivio.segnaPagata(try #require(archivio.bolletta(vecchia)?.prossimaRata).id)

        #expect(archivio.tutteLeBollette.map(\.fornitore) == ["Condominio", "Fibra Casa", "Acque Nord"])
        #expect(archivio.tutteLeBollette.map(\.pagata) == [false, false, true])
    }
}
