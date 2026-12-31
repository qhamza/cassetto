#if DEBUG
import Foundation

/// Archivio di esempio per gli screenshot della build. Esiste solo nelle build di debug del simulatore,
/// va chiesto all'avvio con `-datiInventati` e vive in una cartella temporanea: non tocca mai i dati veri.
@MainActor
enum DatiInventati {
    enum Schermata: String {
        case daPagare, dettaglio, modulo
    }

    static var richiesti: Bool {
        ProcessInfo.processInfo.arguments.contains("-datiInventati")
    }

    /// La schermata da mostrare subito, indicata con `-schermata <nome>`.
    static var schermata: Schermata {
        UserDefaults.standard.string(forKey: "schermata").flatMap(Schermata.init) ?? .daPagare
    }

    static func archivio() throws -> Archivio {
        let oggi = Giorno(2027, 1, 8).istante(in: .delTelefono)
        let archivio = try Archivio(
            memoria: .temporaryDirectory.appending(path: "inventati-\(UUID().uuidString)"),
            adesso: { oggi }
        )
        try archivio.salva(ModuloBolletta(
            fornitore: "Acque Nord", importo: "64,20", scadenza: Giorno(2027, 1, 5), categoria: .casa
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Energia Viva", importo: "92,40", scadenza: Giorno(2027, 1, 12), categoria: .casa,
            periodo: "Novembre e dicembre 2026", numero: "EV-0042", note: "Lettura del contatore già inviata."
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Condominio", importo: "120", scadenza: Giorno(2027, 1, 15), categoria: .casa
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Fibra Casa", importo: "29,90", scadenza: Giorno(2027, 1, 20), categoria: .casa
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Bollo auto", importo: "186,30", scadenza: Giorno(2027, 1, 31), categoria: .auto
        ))
        return archivio
    }
}
#endif
