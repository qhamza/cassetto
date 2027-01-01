#if DEBUG
import Foundation

/// Archivio di esempio per gli screenshot della build. Esiste solo nelle build di debug del simulatore,
/// va chiesto all'avvio con `-datiInventati` e vive in una cartella temporanea: non tocca mai i dati veri.
@MainActor
enum DatiInventati {
    enum Schermata: String {
        case daPagare, archivio, dettaglio, pagamento, modulo, rate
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
            fornitore: "Acque Nord",
            rate: [ModuloRata(importo: "64,20", scadenza: Giorno(2027, 1, 5))],
            categoria: .casa
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Energia Viva",
            rate: [ModuloRata(importo: "92,40", scadenza: Giorno(2027, 1, 12))],
            categoria: .casa,
            periodo: "Novembre e dicembre 2026", numero: "EV-0042", note: "Lettura del contatore già inviata."
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Condominio",
            rate: [1, 4, 7].map { ModuloRata(importo: "120", scadenza: Giorno(2027, $0, 15)) },
            categoria: .casa
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Fibra Casa", rate: [ModuloRata(importo: "29,90", scadenza: Giorno(2027, 1, 20))],
            addebitoAutomatico: true, categoria: .casa
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Bollo auto",
            rate: [ModuloRata(importo: "186,30", scadenza: Giorno(2027, 1, 31))],
            categoria: .auto
        ))
        try archivio.salva(ModuloBolletta(
            fornitore: "Assicurazione", rate: [ModuloRata(importo: "41,50", scadenza: Giorno(2027, 1, 7))],
            addebitoAutomatico: true, categoria: .auto
        ))
        let pagata = try archivio.salva(ModuloBolletta(
            fornitore: "Energia Viva",
            rate: [ModuloRata(importo: "88,10", scadenza: Giorno(2026, 11, 12))],
            categoria: .casa
        ))
        if let rata = archivio.bolletta(pagata)?.prossimaRata {
            try archivio.registra(Pagamento(data: Giorno(2026, 11, 10), metodo: .bonifico), per: rata.id)
        }
        return archivio
    }
}
#endif
