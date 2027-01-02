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

/// Aggiunge l'Addebito automatico della Bolletta e il metodo di pagamento della Rata.
enum SchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }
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
        /// Il valore predefinito serve alla migrazione delle Bollette già presenti.
        var addebitoAutomatico: Bool = false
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
        var metodo: String?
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

/// Aggiunge lo stato Da completare e l'Originale.
enum SchemaV3: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(3, 0, 0) }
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
        /// Il valore predefinito serve alla migrazione delle Bollette già presenti.
        var addebitoAutomatico: Bool = false
        /// Il valore predefinito serve alla migrazione: gli elementi già presenti sono tutti confermati.
        var daCompletare: Bool = false
        /// Un `DatiProvvisori` in JSON; assente se non è stato scritto nulla o dopo la conferma.
        var datiProvvisori: Data?
        /// Il nome del file nella cartella degli Originali.
        var originale: String?
        var pagineOriginale: Int?
        /// Assente negli elementi aggiunti prima di questa versione.
        var aggiuntoIl: Date?
        /// Previsti per le tappe successive: fine della Garanzia e avvisi del singolo elemento.
        var fineGaranzia: Int?
        var giorniAvviso: [Int]?
        var fornitore: FornitoreSalvato?
        @Relationship(deleteRule: .cascade, inverse: \RataSalvata.elemento) var rate: [RataSalvata]

        init(id: UUID, tipo: TipoElemento, aggiuntoIl: Date) {
            self.id = id
            self.tipo = tipo.rawValue
            self.aggiuntoIl = aggiuntoIl
            self.modificatoIl = aggiuntoIl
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
        var metodo: String?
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
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self, SchemaV3.self] }
    static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self),
            .lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self),
        ]
    }
}

/// I valori di `ElementoSalvato.tipo`.
enum TipoElemento: String {
    case bolletta
}

typealias ElementoSalvato = SchemaV3.ElementoSalvato
typealias RataSalvata = SchemaV3.RataSalvata
typealias FornitoreSalvato = SchemaV3.FornitoreSalvato
