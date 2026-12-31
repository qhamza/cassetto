import Foundation

enum Categoria: String, CaseIterable, Sendable {
    case casa, auto, salute, acquisti, identita, altro
}

struct Rata: Identifiable, Hashable, Sendable {
    let id: UUID
    let importo: Decimal
    let scadenza: Giorno
    let pagataIl: Giorno?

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
    /// In ordine di scadenza; almeno una.
    let rate: [Rata]
    let modificataIl: Date
}

/// Quello che la persona ha scritto nel modulo, prima che l'Archivio lo controlli.
struct ModuloBolletta: Equatable, Sendable {
    var fornitore = ""
    var importo = ""
    var scadenza: Giorno?
    var categoria: Categoria?
    var periodo = ""
    var numero = ""
    var note = ""
}

/// Perché un modulo non può essere salvato.
struct ModuloNonValido: Error, Equatable {
    enum Problema: CaseIterable, Sendable {
        case fornitoreMancante, importoMancante, importoNonValido, scadenzaMancante
    }

    let problemi: Set<Problema>
}
