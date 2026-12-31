import Foundation

// Come si scrivono in italiano i dati dell'Archivio.

extension Locale {
    static let italiana = Locale(identifier: "it_IT")
}

extension Decimal {
    var inEuro: String {
        formatted(.currency(code: "EUR").locale(.italiana))
    }
}

extension Giorno {
    /// Per esempio "15 gennaio 2027".
    var esteso: String { testo(.dateTime.day().month(.wide).year()) }
    /// Per esempio "venerdì 15 gennaio 2027".
    var conGiornoDellaSettimana: String { testo(.dateTime.weekday(.wide).day().month(.wide).year()) }
    var meseBreve: String { testo(.dateTime.month(.abbreviated)) }
    var nomeMese: String { testo(.dateTime.month(.wide)) }

    private func testo(_ formato: Date.FormatStyle) -> String {
        var formato = formato.locale(.italiana)
        formato.calendar = .utc
        formato.timeZone = .gmt
        return istante(in: .utc).formatted(formato)
    }
}

extension DaPagare.Urgenza {
    var titolo: String {
        switch self {
        case .scadute: "Scadute"
        case .prossimi7Giorni: "Prossimi 7 giorni"
        case .piuAvanti: "Più avanti"
        }
    }
}

extension DaPagare.Riga {
    /// Lo stato a parole, così non dipende solo dal colore.
    var stato: String {
        switch giorniMancanti {
        case ..<(-1): "Scaduta da \(-giorniMancanti) giorni"
        case -1: "Scaduta ieri"
        case 0: "Scade oggi"
        case 1: "Scade domani"
        default: "Tra \(giorniMancanti) giorni"
        }
    }
}

extension Categoria {
    var nome: String {
        switch self {
        case .casa: "Casa"
        case .auto: "Auto"
        case .salute: "Salute"
        case .acquisti: "Acquisti"
        case .identita: "Identità"
        case .altro: "Altro"
        }
    }
}

extension BozzaNonValida.Problema {
    var messaggio: String {
        switch self {
        case .fornitoreMancante: "Scrivi chi chiede il pagamento."
        case .importoMancante: "Scrivi l'importo."
        case .importoNonValido: "Scrivi un importo come 92,40."
        case .scadenzaMancante: "Scegli la scadenza."
        }
    }
}
