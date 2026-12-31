import Foundation
import Observation
import SwiftData

/// L'unico modulo con le regole dell'app. Le schermate leggono da qui e comunicano le azioni.
@MainActor
@Observable
final class Archivio {
    /// Il giorno corrente. Va aggiornato con `aggiornaOggi()` quando l'app torna in primo piano o cambia il giorno.
    private(set) var oggi: Giorno
    private var bollette: [Bolletta] = []
    private var fornitori: [FornitoreNoto] = []

    @ObservationIgnored private let contesto: ModelContext
    @ObservationIgnored private let calendario: Calendar
    @ObservationIgnored private let adesso: () -> Date

    /// Apre l'Archivio conservato nella cartella `memoria`, creandola se manca.
    init(
        memoria: URL,
        calendario: Calendar = .delTelefono,
        adesso: @escaping () -> Date = { Date() }
    ) throws {
        try FileManager.default.createDirectory(at: memoria, withIntermediateDirectories: true)
        let schema = Schema(versionedSchema: SchemaV1.self)
        let contenitore = try ModelContainer(
            for: schema,
            migrationPlan: PianoDiMigrazione.self,
            configurations: ModelConfiguration(schema: schema, url: memoria.appending(path: "Archivio.store"))
        )
        contesto = ModelContext(contenitore)
        contesto.autosaveEnabled = false
        self.calendario = calendario
        self.adesso = adesso
        oggi = Giorno(adesso(), in: calendario)
        mostra(try elementi())
    }

    func aggiornaOggi() {
        let attuale = Giorno(adesso(), in: calendario)
        if attuale != oggi { oggi = attuale }
    }

    var daPagare: DaPagare {
        DaPagare(bollette, oggi: oggi)
    }

    func bolletta(_ id: Bolletta.ID) -> Bolletta? {
        bollette.first { $0.id == id }
    }

    /// Aggiunge una nuova Bolletta. Se il modulo non supera i controlli lancia `ModuloNonValido`.
    @discardableResult
    func salva(_ modulo: ModuloBolletta) throws -> Bolletta.ID {
        let dati = try DatiBolletta(modulo)
        let id = UUID()
        try scrivi {
            let elemento = ElementoSalvato(id: id, tipo: .bolletta, modificatoIl: adesso())
            contesto.insert(elemento)
            let rata = RataSalvata(id: UUID(), centesimi: dati.centesimi, scadenza: dati.scadenza.codice)
            contesto.insert(rata)
            elemento.rate.append(rata)
            try applica(dati, a: elemento)
        }
        return id
    }

    /// I dati attuali di una Bolletta, pronti da correggere e ripassare a `modifica`.
    func modulo(di id: Bolletta.ID) -> ModuloBolletta? {
        bolletta(id).map(ModuloBolletta.init)
    }

    /// Sostituisce i dati di una Bolletta. Identificativi e pagamento restano gli stessi.
    func modifica(_ id: Bolletta.ID, con modulo: ModuloBolletta) throws {
        let dati = try DatiBolletta(modulo)
        try scrivi {
            guard let elemento = try elementi().first(where: { $0.id == id }), let rata = elemento.rate.min(by: { $0.scadenza < $1.scadenza }) else {
                throw ElementoInesistente()
            }
            rata.centesimi = dati.centesimi
            rata.scadenza = dati.scadenza.codice
            try applica(dati, a: elemento)
            elemento.modificatoIl = adesso()
        }
    }

    /// Registra il pagamento con la data di oggi. Una Rata già Pagata conserva la sua data.
    func segnaPagata(_ rata: Rata.ID) throws {
        aggiornaOggi()
        try cambiaPagamento(di: rata) { $0 ?? oggi }
    }

    func annullaPagamento(_ rata: Rata.ID) throws {
        try cambiaPagamento(di: rata) { _ in nil }
    }

    /// I Fornitori già usati con una parola che inizia come `testo`, senza badare a maiuscole e accenti.
    /// Un nome già scritto per intero non viene riproposto.
    func fornitoriSuggeriti(per testo: String) -> [String] {
        let cercato = testo.confrontabile
        guard !cercato.isEmpty else { return [] }
        return fornitori.map(\.nome).filter { nome in
            nome != testo && (" " + nome.confrontabile).contains(" " + cercato)
        }
    }

    /// L'ultima Categoria scelta per questo Fornitore.
    func categoriaProposta(perFornitore nome: String) -> Categoria? {
        fornitori.first { $0.nome.confrontabile == nome.confrontabile }?.categoria
    }

    private func applica(_ dati: DatiBolletta, a elemento: ElementoSalvato) throws {
        let precedente = elemento.fornitore
        let fornitore = try fornitore(chiamato: dati.fornitore)
        if fornitore === precedente, fornitore.nome != dati.fornitore {
            // Stesso Fornitore scritto in un altro modo: la persona sta correggendo il nome.
            fornitore.nome = dati.fornitore
            fornitore.modificatoIl = adesso()
        }
        if let categoria = dati.categoria?.rawValue, categoria != elemento.categoria || fornitore !== precedente {
            fornitore.categoria = categoria
            fornitore.modificatoIl = adesso()
        }
        elemento.fornitore = fornitore
        elemento.categoria = dati.categoria?.rawValue
        elemento.periodo = dati.periodo
        elemento.numero = dati.numero
        elemento.note = dati.note
    }

    /// Il Fornitore con questo nome, creato se è la prima volta che compare.
    private func fornitore(chiamato nome: String) throws -> FornitoreSalvato {
        let noti = try contesto.fetch(FetchDescriptor<FornitoreSalvato>())
        if let noto = noti.first(where: { $0.nome.confrontabile == nome.confrontabile }) {
            if try !elementi().contains(where: { $0.fornitore === noto }) {
                // Nessuno lo usa più: era un nome corretto in seguito, non una scelta da ricordare.
                noto.nome = nome
                noto.categoria = nil
                noto.modificatoIl = adesso()
            }
            return noto
        }
        let nuovo = FornitoreSalvato(id: UUID(), nome: nome, modificatoIl: adesso())
        contesto.insert(nuovo)
        return nuovo
    }

    private func cambiaPagamento(di id: Rata.ID, _ nuovaData: (Giorno?) -> Giorno?) throws {
        try scrivi {
            for elemento in try elementi() {
                guard let rata = elemento.rate.first(where: { $0.id == id }) else { continue }
                let nuova = nuovaData(rata.pagataIl.map(Giorno.init(codice:)))?.codice
                if nuova != rata.pagataIl {
                    rata.pagataIl = nuova
                    elemento.modificatoIl = adesso()
                }
                return
            }
            throw ElementoInesistente()
        }
    }

    /// Esegue una modifica tutta o niente: se qualcosa fallisce i dati restano com'erano.
    private func scrivi(_ modifica: () throws -> Void) throws {
        do {
            try modifica()
            // Si legge prima di salvare: dopo il salvataggio nulla può più fallire,
            // e un errore significa sempre che i dati non sono cambiati.
            let elementi = try elementi()
            try contesto.save()
            mostra(elementi)
        } catch {
            contesto.rollback()
            throw error
        }
    }

    private func mostra(_ elementi: [ElementoSalvato]) {
        bollette = elementi.filter { $0.tipo == TipoElemento.bolletta.rawValue }.map(Bolletta.init)

        var visti: Set<UUID> = []
        fornitori = elementi
            .compactMap(\.fornitore)
            .filter { visti.insert($0.id).inserted }
            .map { FornitoreNoto(nome: $0.nome, categoria: $0.categoria.flatMap(Categoria.init)) }
            .sorted { $0.nome.confrontabile < $1.nome.confrontabile }
    }

    private func elementi() throws -> [ElementoSalvato] {
        try contesto.fetch(FetchDescriptor<ElementoSalvato>(predicate: #Predicate { $0.eliminatoIl == nil }))
    }
}

/// L'elemento richiesto non è più nell'Archivio.
struct ElementoInesistente: Error {}

private struct FornitoreNoto {
    let nome: String
    let categoria: Categoria?
}

private extension String {
    /// Forma per confrontare i nomi senza badare a maiuscole, accenti e spazi ai bordi.
    var confrontabile: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .italiana)
    }
}

private extension ModuloBolletta {
    init(_ bolletta: Bolletta) {
        self.init(
            fornitore: bolletta.fornitore,
            importo: bolletta.rate.first?.importo.formatted(
                .number.precision(.fractionLength(2)).grouping(.never).locale(.italiana)
            ) ?? "",
            scadenza: bolletta.rate.first?.scadenza,
            categoria: bolletta.categoria,
            periodo: bolletta.periodo ?? "",
            numero: bolletta.numero ?? "",
            note: bolletta.note ?? ""
        )
    }
}

private extension Bolletta {
    init(_ salvata: ElementoSalvato) {
        self.init(
            id: salvata.id,
            fornitore: salvata.fornitore?.nome ?? "",
            categoria: salvata.categoria.flatMap(Categoria.init),
            periodo: salvata.periodo,
            numero: salvata.numero,
            note: salvata.note,
            rate: salvata.rate.map(Rata.init).sorted { $0.scadenza < $1.scadenza },
            modificataIl: salvata.modificatoIl
        )
    }
}

private extension Rata {
    init(_ salvata: RataSalvata) {
        self.init(
            id: salvata.id,
            importo: Decimal(salvata.centesimi) / 100,
            scadenza: Giorno(codice: salvata.scadenza),
            pagataIl: salvata.pagataIl.map(Giorno.init(codice:))
        )
    }
}
