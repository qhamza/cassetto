import Foundation

/// Un giorno del calendario, senza orario né fuso: "15 gennaio" resta tale ovunque si trovi il telefono.
struct Giorno: Hashable, Comparable, Sendable {
    let anno: Int
    let mese: Int
    let giorno: Int

    init(_ anno: Int, _ mese: Int, _ giorno: Int) {
        self.anno = anno
        self.mese = mese
        self.giorno = giorno
    }

    /// Il giorno in cui cade un istante, visto dal calendario indicato.
    init(_ istante: Date, in calendario: Calendar) {
        let parti = calendario.dateComponents([.year, .month, .day], from: istante)
        self.init(parti.year!, parti.month!, parti.day!)
    }

    /// Mezzogiorno di questo giorno: serve ai controlli di sistema, che lavorano con istanti.
    func istante(in calendario: Calendar) -> Date {
        calendario.date(from: DateComponents(year: anno, month: mese, day: giorno, hour: 12))!
    }

    /// Quanti giorni mancano a un altro giorno; negativo se è già passato.
    func giorni(finoA altro: Giorno) -> Int {
        // In UTC ogni giorno dura 24 ore: il cambio dell'ora non sposta il conto.
        let calendario = Calendar.utc
        return calendario.dateComponents(
            [.day], from: istante(in: calendario), to: altro.istante(in: calendario)
        ).day!
    }

    static func < (a: Giorno, b: Giorno) -> Bool {
        a.codice < b.codice
    }
}

extension Giorno {
    /// Forma conservata nel database: 15 gennaio 2027 è 20270115.
    var codice: Int { anno * 10_000 + mese * 100 + giorno }

    init(codice: Int) {
        self.init(codice / 10_000, codice / 100 % 100, codice % 100)
    }
}

extension Calendar {
    /// Gregoriano italiano (la settimana inizia di lunedì) con il fuso del telefono.
    static var delTelefono: Calendar {
        var calendario = Calendar(identifier: .gregorian)
        calendario.locale = .italiana
        calendario.timeZone = .autoupdatingCurrent
        return calendario
    }
}

extension Calendar {
    static let utc: Calendar = {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = .gmt
        return calendario
    }()
}

extension Locale {
    static let italiana = Locale(identifier: "it_IT")
}
