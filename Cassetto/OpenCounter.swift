import Foundation

/// Conta le aperture dell'app: serve a verificare che i dati sopravvivano a rinnovi e aggiornamenti.
struct OpenCounter {
    static let key = "openCount"
    let defaults: UserDefaults

    func increment() -> Int {
        let count = defaults.integer(forKey: Self.key) + 1
        defaults.set(count, forKey: Self.key)
        return count
    }
}
