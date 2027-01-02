import Foundation
import UIKit

/// Il file o la scansione da cui nasce un elemento, così com'è arrivato.
struct Originale: Hashable, Identifiable, Sendable {
    enum Formato: Sendable {
        case pdf, immagine
    }

    let file: URL
    let pagine: Int

    var id: URL { file }
    var formato: Formato { file.pathExtension == Self.estensionePDF ? .pdf : .immagine }

    static let estensionePDF = "pdf"
}

/// Le pagine appena scansionate, chieste una alla volta per non tenerle tutte in memoria.
struct Scansione {
    let pagine: Int
    /// La pagina con questo indice, a partire da 0.
    let pagina: @MainActor (Int) -> UIImage
}

/// Un elemento già al sicuro con il suo Originale, di cui la persona non ha ancora confermato i dati.
/// Non è una `Bolletta`, che ha sempre Fornitore, importo e scadenza: così resta fuori da totali, Rate e pagamenti.
struct DaCompletare: Identifiable, Equatable, Sendable {
    let id: UUID
    /// I dati come li ha lasciati la persona, anche parziali o non validi.
    let modulo: ModuloBolletta
    let originale: Originale?
    let aggiuntoIl: Giorno
}

/// Perché un file non può diventare un Originale.
enum OriginaleNonValido: Error {
    /// Vuoto, danneggiato o senza pagine.
    case illeggibile
    case protettoDaPassword
    case nonSupportato
}
