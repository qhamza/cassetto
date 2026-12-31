import Foundation
import Testing
@testable import Cassetto

@MainActor
struct BollettaTests {
    let prova = ArchivioDiProva()

    @Test func unaBollettaSiRitrovaDopoIlRiavvio() throws {
        var modulo = ModuloBolletta.prova(categoria: .casa)
        modulo.periodo = "Dicembre 2026"
        modulo.numero = "A-17"
        modulo.note = "Contatore nuovo"
        let id = try prova.apri().salva(modulo)

        let bolletta = try #require(try prova.apri().bolletta(id))
        #expect(bolletta.id == id)
        #expect(bolletta.fornitore == "Energia Viva")
        #expect(bolletta.categoria == .casa)
        #expect(bolletta.periodo == "Dicembre 2026")
        #expect(bolletta.numero == "A-17")
        #expect(bolletta.note == "Contatore nuovo")
        #expect(bolletta.modificataIl == prova.adesso)
        #expect(bolletta.rate.count == 1)
        #expect(bolletta.rate.first?.importo == Decimal(string: "92.40"))
        #expect(bolletta.rate.first?.scadenza == Giorno(2027, 1, 12))
        #expect(bolletta.rate.first?.pagataIl == nil)
    }

    @Test func senzaDatiObbligatoriNonSiSalva() throws {
        let archivio = try prova.apri()

        #expect(throws: ModuloNonValido(problemi: [.fornitoreMancante, .importoMancante, .scadenzaMancante])) {
            try archivio.salva(ModuloBolletta())
        }
        #expect(throws: ModuloNonValido(problemi: [.fornitoreMancante])) {
            try archivio.salva(.prova("  "))
        }
        #expect(throws: ModuloNonValido(problemi: [.importoMancante])) {
            try archivio.salva(.prova("Energia Viva", " "))
        }
        #expect(throws: ModuloNonValido(problemi: [.scadenzaMancante])) {
            try archivio.salva(.prova(scadenza: nil))
        }
        #expect(archivio.daPagare.gruppi.isEmpty)
        #expect(try prova.apri().daPagare.gruppi.isEmpty)
    }

    @Test(arguments: [
        ("92,40", "92.40"), ("92.4", "92.4"), ("120", "120"), ("0,01", "0.01"), (",50", "0.50"),
        ("1.234,56", "1234.56"), ("1,234.56", "1234.56"), ("1.234", "1234"), ("1.234.567", "1234567"),
        (" 78,50 € ", "78.50"), ("9999999,99", "9999999.99"),
    ])
    func gliImportiRestanoEsatti(scritto: String, atteso: String) throws {
        let id = try prova.apri().salva(.prova("Energia Viva", scritto))
        #expect(try prova.apri().bolletta(id)?.rate.first?.importo == Decimal(string: atteso))
    }

    @Test(arguments: [
        "abc", "0", "0,00", "-5", "12,345", "1,2,3", "12.34.56", "1.23,45", "12 euro", ",", "1e5", "٣",
        "99999999999999999999",
    ])
    func unImportoIncomprensibileNonSiSalva(scritto: String) throws {
        let archivio = try prova.apri()
        #expect(throws: ModuloNonValido(problemi: [.importoNonValido])) {
            try archivio.salva(.prova("Energia Viva", scritto))
        }
    }

    @Test func ilModuloDiceCheCosaCorreggere() {
        #expect(ModuloBolletta().problemi == [.fornitoreMancante, .importoMancante, .scadenzaMancante])
        #expect(ModuloBolletta.prova("Energia Viva", "boh").problemi == [.importoNonValido])
        #expect(ModuloBolletta.prova().problemi.isEmpty)
    }

    @Test func laScadenzaNonCambiaConIlFuso() throws {
        let id = try prova.apri().salva(.prova(scadenza: Giorno(2027, 3, 28)))
        prova.calendario = ArchivioDiProva.calendario(fuso: "Pacific/Honolulu")
        #expect(try prova.apri().bolletta(id)?.rate.first?.scadenza == Giorno(2027, 3, 28))
    }

    @Test func iCampiFacoltativiVuotiRestanoAssenti() throws {
        var modulo = ModuloBolletta.prova(" Energia Viva ")
        modulo.note = "  \n"
        let archivio = try prova.apri()
        let bolletta = try #require(archivio.bolletta(try archivio.salva(modulo)))
        #expect(bolletta.fornitore == "Energia Viva")
        #expect(bolletta.categoria == nil)
        #expect(bolletta.periodo == nil)
        #expect(bolletta.numero == nil)
        #expect(bolletta.note == nil)
    }
}
