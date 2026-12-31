import Foundation

/// I dati di un modulo che ha superato i controlli.
struct DatiBolletta {
    let fornitore: String
    let centesimi: Int
    let scadenza: Giorno
    let categoria: Categoria?
    let periodo: String?
    let numero: String?
    let note: String?

    init(_ modulo: ModuloBolletta) throws(ModuloNonValido) {
        var problemi: Set<ModuloNonValido.Problema> = []

        let fornitore = modulo.fornitore.pulito
        if fornitore == nil { problemi.insert(.fornitoreMancante) }

        let importo = modulo.importo.pulito
        let centesimi = importo.flatMap(Self.centesimi)
        if importo == nil {
            problemi.insert(.importoMancante)
        } else if centesimi == nil {
            problemi.insert(.importoNonValido)
        }

        if modulo.scadenza == nil { problemi.insert(.scadenzaMancante) }

        guard let fornitore, let centesimi, let scadenza = modulo.scadenza else {
            throw ModuloNonValido(problemi: problemi)
        }
        self.fornitore = fornitore
        self.centesimi = centesimi
        self.scadenza = scadenza
        categoria = modulo.categoria
        periodo = modulo.periodo.pulito
        numero = modulo.numero.pulito
        note = modulo.note.pulito
    }

    /// Legge un importo scritto a mano, con virgola o punto. Se è ambiguo restituisce `nil`
    /// invece di indovinare: "12,345" potrebbe essere 12 o 12 mila euro.
    private static func centesimi(_ testo: String) -> Int? {
        let cifre = testo.filter { !$0.isWhitespace && $0 != "€" }
        let forme = [
            #"^[0-9]*([.,][0-9]{1,2})?$"#,
            #"^[0-9]{1,3}(\.[0-9]{3})+(,[0-9]{1,2})?$"#,
            #"^[0-9]{1,3}(,[0-9]{3})+\.[0-9]{1,2}$"#,
        ]
        guard forme.contains(where: { cifre.range(of: $0, options: .regularExpression) != nil }) else {
            return nil
        }

        let separatore = cifre.lastIndex { $0 == "," || $0 == "." }
        let decimali = separatore.map { cifre[cifre.index(after: $0)...] }.flatMap { $0.count <= 2 ? $0 : nil } ?? ""
        let interi = cifre.dropLast(decimali.isEmpty ? 0 : decimali.count + 1).filter { $0 != "." && $0 != "," }
        // Oltre dieci cifre è un errore di battitura, e i totali restano lontani dai limiti di Int.
        guard interi.count <= 10,
              let euro = Int(interi.isEmpty ? "0" : String(interi)),
              let resto = Int(decimali.padding(toLength: 2, withPad: "0", startingAt: 0))
        else { return nil }

        let totale = euro * 100 + resto
        return totale > 0 ? totale : nil
    }
}

extension ModuloBolletta {
    /// Che cosa impedisce di salvare il modulo così com'è; vuoto se è pronto.
    var problemi: Set<ModuloNonValido.Problema> {
        do {
            _ = try DatiBolletta(self)
            return []
        } catch {
            return error.problemi
        }
    }
}

private extension String {
    /// Senza spazi ai bordi; `nil` se non resta nulla.
    var pulito: String? {
        let testo = trimmingCharacters(in: .whitespacesAndNewlines)
        return testo.isEmpty ? nil : testo
    }
}
