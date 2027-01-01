import Foundation
@testable import Cassetto

/// Un Archivio con la persistenza vera in una cartella temporanea e un orologio da spostare a mano.
@MainActor
final class ArchivioDiProva {
    let cartella = FileManager.default.temporaryDirectory.appending(path: "test-\(UUID().uuidString)")
    var adesso: Date
    var calendario: Calendar

    init(oggi: Giorno = Giorno(2027, 1, 8)) {
        calendario = Self.calendario(fuso: "Europe/Rome")
        adesso = oggi.istante(in: calendario)
    }

    deinit {
        try? FileManager.default.removeItem(at: cartella)
    }

    static func calendario(fuso: String) -> Calendar {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = TimeZone(identifier: fuso)!
        return calendario
    }

    /// Ogni chiamata equivale a un avvio dell'app sugli stessi dati.
    func apri() throws -> Archivio {
        try Archivio(memoria: cartella, calendario: calendario, adesso: { self.adesso })
    }
}

extension ModuloBolletta {
    static func prova(
        _ fornitore: String = "Energia Viva", _ importo: String = "92,40",
        scadenza: Giorno? = Giorno(2027, 1, 12), categoria: Categoria? = nil
    ) -> ModuloBolletta {
        ModuloBolletta(
            fornitore: fornitore, rate: [ModuloRata(importo: importo, scadenza: scadenza)], categoria: categoria
        )
    }

    static func aRate(
        _ rate: [(importo: String, scadenza: Giorno)], fornitore: String = "Condominio", addebitoAutomatico: Bool = false
    ) -> ModuloBolletta {
        ModuloBolletta(
            fornitore: fornitore, rate: rate.map { ModuloRata(importo: $0.importo, scadenza: $0.scadenza) },
            addebitoAutomatico: addebitoAutomatico
        )
    }
}
