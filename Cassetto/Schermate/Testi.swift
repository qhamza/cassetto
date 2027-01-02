import Foundation

// Come si scrivono in italiano i dati dell'Archivio.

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

extension Bolletta {
    /// Per esempio "Rata 1 di 3"; assente se la Bolletta non è divisa.
    func etichetta(di rata: Rata) -> String? {
        guard rate.count > 1, let numero = posizione(di: rata.id) else { return nil }
        return "Rata \(numero) di \(rate.count)"
    }

    /// Per esempio "Condominio, rata 1", oppure solo il Fornitore se la Bolletta non è divisa.
    func nome(di rata: Rata) -> String {
        guard rate.count > 1, let numero = posizione(di: rata.id) else { return fornitore }
        return "\(fornitore), rata \(numero)"
    }

    /// Una riga per riconoscere la Bolletta in un elenco.
    var riepilogo: String {
        if rate.count > 1 {
            let pagate = rate.filter { $0.pagataIl != nil }.count
            return "\(pagate) di \(rate.count) rate pagate"
        }
        if let pagataIl = rate.first?.pagataIl { return "Pagata il \(pagataIl.esteso)" }
        return rate.first.map { "Scadenza: \($0.scadenza.esteso)" } ?? ""
    }
}

extension DaCompletare {
    /// Il Fornitore, se è già stato scritto.
    var nome: String? {
        let nome = modulo.fornitore.trimmingCharacters(in: .whitespacesAndNewlines)
        return nome.isEmpty ? nil : nome
    }
}

extension Originale {
    /// Per esempio "PDF, 2 pagine".
    var descrizione: String {
        let tipo = switch formato {
        case .pdf: "PDF"
        case .immagine: "Immagine"
        }
        if formato == .immagine, pagine == 1 { return tipo }
        return "\(tipo), \(pagine == 1 ? "1 pagina" : "\(pagine) pagine")"
    }
}

extension DaPagare.Riga {
    /// Per esempio "Rata 1 di 3"; assente se la Bolletta non è divisa.
    var etichettaRata: String? {
        totaleRate > 1 ? "Rata \(numero) di \(totaleRate)" : nil
    }

    /// Lo stato a parole, così non dipende solo dal colore.
    var stato: String {
        if chiedeConferma { return "Addebito avvenuto?" }
        if addebitoAutomatico {
            return giorniMancanti == 1 ? "Addebito domani" : "Addebito tra \(giorniMancanti) giorni"
        }
        return switch giorniMancanti {
        case ..<(-1): "Scaduta da \(-giorniMancanti) giorni"
        case -1: "Scaduta ieri"
        case 0: "Scade oggi"
        case 1: "Scade domani"
        default: "Tra \(giorniMancanti) giorni"
        }
    }
}

extension MetodoDiPagamento {
    var nome: String {
        switch self {
        case .contanti: "Contanti"
        case .carta: "Carta"
        case .bonifico: "Bonifico"
        case .bollettino: "Bollettino"
        case .altro: "Altro"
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

extension ModuloNonValido.Problema {
    var messaggio: String {
        switch self {
        case .fornitoreMancante: "Scrivi chi chiede il pagamento."
        case .importoMancante: "Scrivi l'importo."
        case .importoNonValido: "Scrivi un importo come 92,40."
        case .scadenzaMancante: "Scegli la scadenza."
        }
    }
}

extension OriginaleNonValido {
    var messaggio: String {
        switch self {
        case .illeggibile: "Il file è vuoto o danneggiato."
        case .protettoDaPassword: "Il PDF è protetto da una password. Salvane una copia senza password e riprova."
        case .nonSupportato: "Puoi aggiungere solo PDF e immagini."
        }
    }
}
