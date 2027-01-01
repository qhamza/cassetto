import Foundation
import SwiftData
import Testing
@testable import Cassetto

@MainActor
struct MigrazioneTests {
    let prova = ArchivioDiProva()

    /// Scrive i dati come faceva la versione 0.2, prima delle Rate e dell'Addebito automatico.
    private func scriviVersione1(bolletta: UUID, rata: UUID) throws {
        try FileManager.default.createDirectory(at: prova.cartella, withIntermediateDirectories: true)
        let schema = Schema(versionedSchema: SchemaV1.self)
        let contenitore = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, url: prova.cartella.appending(path: "Archivio.store"))
        )
        let contesto = ModelContext(contenitore)
        let elemento = SchemaV1.ElementoSalvato(id: bolletta, tipo: .bolletta, modificatoIl: prova.adesso)
        contesto.insert(elemento)
        elemento.categoria = "casa"
        elemento.periodo = "Dicembre 2026"
        elemento.numero = "A-17"
        elemento.note = "Contatore nuovo"
        let salvata = SchemaV1.RataSalvata(id: rata, centesimi: 9240, scadenza: 2027_01_12)
        contesto.insert(salvata)
        salvata.pagataIl = 2027_01_07
        elemento.rate.append(salvata)
        let fornitore = SchemaV1.FornitoreSalvato(id: UUID(), nome: "Energia Viva", modificatoIl: prova.adesso)
        contesto.insert(fornitore)
        fornitore.categoria = "casa"
        elemento.fornitore = fornitore
        try contesto.save()
    }

    @Test func leBolletteDellaVersionePrecedenteRestanoIntatte() throws {
        let id = UUID(), rata = UUID()
        try scriviVersione1(bolletta: id, rata: rata)

        let archivio = try prova.apri()
        #expect(archivio.bolletta(id) == Bolletta(
            id: id, fornitore: "Energia Viva", categoria: .casa, periodo: "Dicembre 2026", numero: "A-17",
            note: "Contatore nuovo", addebitoAutomatico: false,
            rate: [Rata(
                id: rata, importo: Decimal(string: "92.40")!, scadenza: Giorno(2027, 1, 12),
                pagamento: Pagamento(data: Giorno(2027, 1, 7))
            )],
            modificataIl: prova.adesso
        ))
        #expect(archivio.categoriaProposta(perFornitore: "Energia Viva") == .casa)

        // E si possono usare con le novità.
        try archivio.registra(Pagamento(data: Giorno(2027, 1, 6), metodo: .carta), per: rata)
        #expect(try prova.apri().bolletta(id)?.rate.first?.pagamento?.metodo == .carta)
    }
}
