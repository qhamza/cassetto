import Foundation

enum Categoria: String, CaseIterable, Sendable {
    case casa, auto, salute, acquisti, identita, altro
}

enum MetodoDiPagamento: String, CaseIterable, Sendable {
    case contanti, carta, bonifico, bollettino, altro
}

struct Pagamento: Hashable, Sendable {
    let data: Giorno
    var metodo: MetodoDiPagamento?
}

struct Rata: Identifiable, Hashable, Sendable {
    let id: UUID
    let importo: Decimal
    let scadenza: Giorno
    /// Assente finché la Rata non è Pagata.
    let pagamento: Pagamento?

    var pagataIl: Giorno? { pagamento?.data }

    /// Una Rata che scade oggi non è ancora Scaduta.
    func scaduta(al oggi: Giorno) -> Bool {
        pagataIl == nil && scadenza < oggi
    }
}

struct Bolletta: Identifiable, Hashable, Sendable {
    let id: UUID
    let fornitore: String
    let categoria: Categoria?
    let periodo: String?
    let numero: String?
    let note: String?
    let addebitoAutomatico: Bool
    /// In ordine di scadenza; almeno una.
    let rate: [Rata]
    /// Assente se la Bolletta è stata inserita a mano.
    let originale: Originale?
    let modificataIl: Date

    /// Una Bolletta è Pagata solo quando lo sono tutte le sue Rate.
    var pagata: Bool { prossimaRata == nil }

    /// La prima Rata ancora da pagare.
    var prossimaRata: Rata? { rate.first { $0.pagataIl == nil } }

    var totale: Decimal { rate.reduce(0) { $0 + $1.importo } }

    /// La posizione di una Rata tra quelle della Bolletta, a partire da 1.
    func posizione(di rata: Rata.ID) -> Int? {
        rate.firstIndex { $0.id == rata }.map { $0 + 1 }
    }

    /// Dal giorno della scadenza la persona deve confermare che l'Addebito automatico è avvenuto.
    func chiedeConferma(_ rata: Rata, al oggi: Giorno) -> Bool {
        addebitoAutomatico && rata.pagataIl == nil && rata.scadenza <= oggi
    }
}

/// Quello che la persona ha scritto nel modulo, prima che l'Archivio lo controlli.
struct ModuloBolletta: Equatable, Sendable {
    var fornitore = ""
    var rate = [ModuloRata()]
    var addebitoAutomatico = false
    var categoria: Categoria?
    var periodo = ""
    var numero = ""
    var note = ""
}

/// Importo e scadenza di una Rata come li ha scritti la persona.
struct ModuloRata: Identifiable, Equatable, Sendable {
    /// Quello della Rata da correggere; per una Rata nuova serve solo a distinguerla nel modulo.
    var id = UUID()
    var importo = ""
    var scadenza: Giorno?
}

/// Perché un modulo non può essere salvato.
struct ModuloNonValido: Error, Equatable {
    enum Problema: CaseIterable, Sendable {
        case fornitoreMancante, importoMancante, importoNonValido, scadenzaMancante
    }

    let problemi: Set<Problema>
}
