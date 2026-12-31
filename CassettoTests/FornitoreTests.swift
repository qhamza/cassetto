import Foundation
import Testing
@testable import Cassetto

@MainActor
struct FornitoreTests {
    let prova = ArchivioDiProva()

    @Test func unFornitoreGiaUsatoVieneSuggerito() throws {
        let archivio = try prova.apri()
        try archivio.salva(.prova("Società Elettrica"))
        try archivio.salva(.prova("Acque Nord"))
        try archivio.salva(.prova("Acquedotto"))

        for letto in [archivio, try prova.apri()] {
            #expect(letto.fornitoriSuggeriti(per: "acq") == ["Acque Nord", "Acquedotto"])
            #expect(letto.fornitoriSuggeriti(per: "SOCIETA") == ["Società Elettrica"])
            #expect(letto.fornitoriSuggeriti(per: "nord") == ["Acque Nord"])
            #expect(letto.fornitoriSuggeriti(per: "zzz").isEmpty)
            #expect(letto.fornitoriSuggeriti(per: " ").isEmpty)
            #expect(letto.fornitoriSuggeriti(per: "Acquedotto").isEmpty)
        }
    }

    @Test func loStessoFornitoreScrittoDiversamenteRestaUnoSolo() throws {
        let archivio = try prova.apri()
        try archivio.salva(.prova("Energia Viva"))
        let id = try archivio.salva(.prova("energia viva "))
        #expect(archivio.bolletta(id)?.fornitore == "Energia Viva")
        #expect(archivio.fornitoriSuggeriti(per: "ener") == ["Energia Viva"])
    }

    @Test func correggereIlNomeDelFornitoreValePerTutteLeSueBollette() throws {
        let archivio = try prova.apri()
        let prima = try archivio.salva(.prova("energia viva"))
        let seconda = try archivio.salva(.prova("energia viva"))
        try archivio.modifica(seconda, con: .prova("Energia Viva"))
        #expect(archivio.bolletta(prima)?.fornitore == "Energia Viva")
    }

    @Test func unNomeCheNessunaBollettaUsaPiuNonVieneSuggerito() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova("Enregia Viva"))
        try archivio.modifica(id, con: .prova("Energia Viva"))
        #expect(archivio.fornitoriSuggeriti(per: "en") == ["Energia Viva"])
        #expect(try prova.apri().fornitoriSuggeriti(per: "en") == ["Energia Viva"])
    }

    @Test func unNomeCheNessunaBollettaUsaPiuRiparteDaZero() throws {
        let archivio = try prova.apri()
        let id = try archivio.salva(.prova("ENERGIA viva", categoria: .casa))
        try archivio.modifica(id, con: .prova("Acque Nord"))
        let nuova = try archivio.salva(.prova("Energia Viva"))
        #expect(archivio.bolletta(nuova)?.fornitore == "Energia Viva")
        #expect(archivio.categoriaProposta(perFornitore: "Energia Viva") == nil)
    }

    @Test func ilFornitoreProponeLaSuaCategoria() throws {
        let archivio = try prova.apri()
        try archivio.salva(.prova("Energia Viva", categoria: .casa))
        try archivio.salva(.prova("Energia Viva"))
        try archivio.salva(.prova("Acque Nord"))

        for letto in [archivio, try prova.apri()] {
            #expect(letto.categoriaProposta(perFornitore: "energia viva") == .casa)
            #expect(letto.categoriaProposta(perFornitore: "Acque Nord") == nil)
            #expect(letto.categoriaProposta(perFornitore: "Mai visto") == nil)
        }
    }

    @Test func laCategoriaPropostaELultimaScelta() throws {
        let archivio = try prova.apri()
        let vecchia = try archivio.salva(.prova("Energia Viva", categoria: .casa))
        try archivio.salva(.prova("Energia Viva", categoria: .altro))
        #expect(archivio.categoriaProposta(perFornitore: "Energia Viva") == .altro)

        // Ritoccare una Bolletta vecchia senza cambiarne la Categoria non è una nuova scelta.
        try archivio.modifica(vecchia, con: .prova("Energia Viva", "10", categoria: .casa))
        #expect(archivio.categoriaProposta(perFornitore: "Energia Viva") == .altro)
    }
}
