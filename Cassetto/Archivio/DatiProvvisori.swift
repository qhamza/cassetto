import Foundation

/// I dati di un elemento Da completare come sono stati scritti, anche parziali o non validi.
/// Nel database restano un blocco unico: Fornitore e Rate veri nascono solo con la conferma.
///
/// Ogni campo è facoltativo, così una versione futura può aggiungerne altri e leggere ancora questi.
struct DatiProvvisori: Codable {
    struct Rata: Codable {
        var id: UUID?
        var importo: String?
        var scadenza: Int?
    }

    var fornitore: String?
    var rate: [Rata]?
    var addebitoAutomatico: Bool?
    var categoria: String?
    var periodo: String?
    var numero: String?
    var note: String?

    init(_ modulo: ModuloBolletta) {
        fornitore = modulo.fornitore
        rate = modulo.rate.map { Rata(id: $0.id, importo: $0.importo, scadenza: $0.scadenza?.codice) }
        addebitoAutomatico = modulo.addebitoAutomatico
        categoria = modulo.categoria?.rawValue
        periodo = modulo.periodo
        numero = modulo.numero
        note = modulo.note
    }
}

extension ModuloBolletta {
    init(_ dati: DatiProvvisori) {
        self.init()
        fornitore = dati.fornitore ?? ""
        if let salvate = dati.rate {
            rate = salvate.map {
                ModuloRata(
                    id: $0.id ?? UUID(), importo: $0.importo ?? "", scadenza: $0.scadenza.map(Giorno.init(codice:))
                )
            }
        }
        addebitoAutomatico = dati.addebitoAutomatico ?? false
        categoria = dati.categoria.flatMap(Categoria.init)
        periodo = dati.periodo ?? ""
        numero = dati.numero ?? ""
        note = dati.note ?? ""
    }
}
