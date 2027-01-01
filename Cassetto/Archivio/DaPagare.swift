import Foundation

/// Le Rate non Pagate, raggruppate per urgenza e in ordine di scadenza.
struct DaPagare: Equatable, Sendable {
    /// Rate del mese corrente più quelle Scadute dei mesi precedenti.
    var totale: Decimal = 0
    /// Solo i gruppi con almeno una Rata, dal più urgente.
    var gruppi: [Gruppo] = []

    enum Urgenza: CaseIterable, Sendable {
        case scadute, prossimi7Giorni, piuAvanti
    }

    struct Gruppo: Identifiable, Equatable, Sendable {
        let urgenza: Urgenza
        let righe: [Riga]
        var id: Urgenza { urgenza }
    }

    struct Riga: Identifiable, Equatable, Sendable {
        let bolletta: Bolletta.ID
        let fornitore: String
        let rata: Rata
        /// Per esempio 1 in "Rata 1 di 3".
        let numero: Int
        let totaleRate: Int
        let addebitoAutomatico: Bool
        /// La persona deve dire se l'Addebito automatico è avvenuto.
        let chiedeConferma: Bool
        /// Negativo se la Rata è Scaduta, zero se scade oggi.
        let giorniMancanti: Int
        var id: Rata.ID { rata.id }
    }
}

extension DaPagare {
    init(_ bollette: [Bolletta], oggi: Giorno) {
        let righe = bollette
            .flatMap { bolletta in
                bolletta.rate.enumerated().filter { $0.element.pagataIl == nil }.map { indice, rata in
                    Riga(
                        bolletta: bolletta.id,
                        fornitore: bolletta.fornitore,
                        rata: rata,
                        numero: indice + 1,
                        totaleRate: bolletta.rate.count,
                        addebitoAutomatico: bolletta.addebitoAutomatico,
                        chiedeConferma: bolletta.chiedeConferma(rata, al: oggi),
                        giorniMancanti: oggi.giorni(finoA: rata.scadenza)
                    )
                }
            }
            // A pari scadenza conta il nome, poi l'identificativo: l'ordine non cambia tra una lettura e l'altra.
            .sorted {
                ($0.rata.scadenza, $0.fornitore, $0.id.uuidString) < ($1.rata.scadenza, $1.fornitore, $1.id.uuidString)
            }

        totale = righe
            .filter { ($0.rata.scadenza.anno, $0.rata.scadenza.mese) <= (oggi.anno, oggi.mese) }
            .reduce(0) { $0 + $1.rata.importo }

        let perUrgenza = Dictionary(grouping: righe) { Urgenza($0, oggi: oggi) }
        gruppi = Urgenza.allCases.compactMap { urgenza in
            perUrgenza[urgenza].map { Gruppo(urgenza: urgenza, righe: $0) }
        }
    }
}

private extension DaPagare.Urgenza {
    init(_ riga: DaPagare.Riga, oggi: Giorno) {
        if riga.rata.scaduta(al: oggi) {
            self = .scadute
        } else {
            self = riga.giorniMancanti <= 7 ? .prossimi7Giorni : .piuAvanti
        }
    }
}
