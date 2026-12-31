import Foundation
import SwiftData

/// Forma dei dati su disco. Ogni modifica dopo il primo uso reale richiede una nuova versione
/// e un passaggio in `PianoDiMigrazione`: qui dentro ci sono le bollette vere della persona.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [ElementoSalvato.self, RataSalvata.self, FornitoreSalvato.self]
    }

    @Model
    final class ElementoSalvato {
        @Attribute(.unique) var id: UUID
        var tipo: String
        var modificatoIl: Date
        /// Eliminazione logica, per il cestino e la sincronizzazione futura.
        var eliminatoIl: Date?
        var categoria: String?
        var periodo: String?
        var numero: String?
        var note: String?
        /// Previsti per le tappe successive: fine della Garanzia e avvisi del singolo elemento.
        var fineGaranzia: Int?
        var giorniAvviso: [Int]?
        var fornitore: FornitoreSalvato?
        @Relationship(deleteRule: .cascade, inverse: \RataSalvata.elemento) var rate: [RataSalvata]

        init(id: UUID, tipo: TipoElemento, modificatoIl: Date) {
            self.id = id
            self.tipo = tipo.rawValue
            self.modificatoIl = modificatoIl
            self.rate = []
        }
    }

    @Model
    final class RataSalvata {
        @Attribute(.unique) var id: UUID
        /// In centesimi: SQLite può convertire i decimali in virgola mobile.
        var centesimi: Int
        var scadenza: Int
        var pagataIl: Int?
        var elemento: ElementoSalvato?

        init(id: UUID, centesimi: Int, scadenza: Int) {
            self.id = id
            self.centesimi = centesimi
            self.scadenza = scadenza
        }
    }

    @Model
    final class FornitoreSalvato {
        @Attribute(.unique) var id: UUID
        var nome: String
        var modificatoIl: Date
        /// L'ultima scelta dalla persona, da proporre per la prossima Bolletta.
        var categoria: String?
        @Relationship(deleteRule: .nullify, inverse: \ElementoSalvato.fornitore) var elementi: [ElementoSalvato]

        init(id: UUID, nome: String, modificatoIl: Date) {
            self.id = id
            self.nome = nome
            self.modificatoIl = modificatoIl
            self.elementi = []
        }
    }
}

enum PianoDiMigrazione: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

/// I valori di `ElementoSalvato.tipo`.
enum TipoElemento: String {
    case bolletta
}

typealias ElementoSalvato = SchemaV1.ElementoSalvato
typealias RataSalvata = SchemaV1.RataSalvata
typealias FornitoreSalvato = SchemaV1.FornitoreSalvato
