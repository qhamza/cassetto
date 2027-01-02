import XCTest

/// I percorsi che altrimenti andrebbero provati a mano sull'iPhone. Le regole si provano in `CassettoTests`.
@MainActor
final class PercorsiTests: XCTestCase {
    // MARK: Da un Archivio vuoto

    func testUnaBollettaInseritaAManoSiRitrovaDopoIlRiavvio() {
        let prova = ["-archivioDiProva", UUID().uuidString]
        var app = avvia(prova)
        verifica(app.testo("Niente da pagare"))

        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Inserisci a mano"))
        scrivi("Luce Prova", in: app.textFields["Fornitore"])
        scrivi("92,40", in: app.textFields["Importo in euro"])
        tocca(app.pulsante("Scadenza"))
        tocca(app.pulsante("Scade oggi"))
        tocca(app.pulsante("Salva bolletta"))
        verifica(app.pulsante(cheIniziaCon: "Luce Prova, 92,40"))

        app.terminate()
        app = avvia(prova)
        verifica(app.pulsante(cheIniziaCon: "Luce Prova, 92,40"))
    }

    func testIlModuloIncompletoDiceCheCosaMancaESiPuoScartare() {
        let app = avvia(["-archivioDiProva", UUID().uuidString])
        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Inserisci a mano"))
        tocca(app.pulsante("Salva bolletta"))
        verifica(app.testo("Scrivi chi chiede il pagamento."))
        verifica(app.testo("Scrivi l'importo."))
        verifica(app.testo("Scegli la scadenza."))

        scrivi("Luce Prova", in: app.textFields["Fornitore"])
        verificaAssente(app.testo("Scrivi chi chiede il pagamento."))

        tocca(app.pulsante("Annulla"))
        tocca(app.pulsante("Scarta"))
        verifica(app.testo("Niente da pagare"))
    }

    // MARK: Dai documenti
    // Lo scanner e il selettore dei file sono sostituiti; da ciò che consegnano in poi il codice è quello vero.

    func testUnaScansioneSiCompletaPiuTardi() {
        let prova = ["-archivioDiProva", UUID().uuidString, "-scansioneDiProva", "3"]
        var app = avvia(prova)
        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Scansiona"))
        verifica(app.pulsante("Conferma bolletta"))
        tocca(app.pulsante("Più tardi"))
        verifica(app.pulsante("1 bolletta da completare"))

        // Anche i dati scritti a metà si ritrovano dopo il riavvio.
        tocca(app.pulsante("1 bolletta da completare"))
        scrivi("Luce Prova", in: app.textFields["Fornitore"])
        tocca(app.pulsante("Più tardi"))
        verifica(app.pulsante("1 bolletta da completare"))
        app.terminate()
        app = avvia(prova)
        verifica(app.testo("Niente da pagare"))
        tocca(app.pulsante("1 bolletta da completare"))
        let fornitore = app.textFields["Fornitore"]
        verifica(fornitore)
        XCTAssertEqual(fornitore.value as? String, "Luce Prova")

        // Senza i dati obbligatori non si conferma.
        tocca(app.pulsante("Conferma bolletta"))
        verifica(app.testo("Scrivi l'importo."))

        scrivi("92,40", in: app.textFields["Importo in euro"])
        tocca(app.pulsante("Fine"))
        tocca(app.pulsante("Scadenza"))
        tocca(app.pulsante("Scade oggi"))
        tocca(app.pulsante("Conferma bolletta"))
        let riga = app.pulsante(cheIniziaCon: "Luce Prova, 92,40")
        verifica(riga)
        verificaAssente(app.pulsante("da completare"))

        tocca(riga)
        tocca(app.pulsante("PDF, 3 pagine"))
        // Si può condividere solo ciò che si è riusciti ad aprire.
        verifica(app.pulsante("Condividi"))
        tocca(app.pulsante("Chiudi"))
        verifica(app.pulsante("Segna pagata"))
    }

    func testUnaScansioneNonSalvataSiPuoRiprovare() {
        let app = avvia([
            "-archivioDiProva", UUID().uuidString, "-scansioneDiProva", "2", "-scansioneGuasta", "YES",
        ])
        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Scansiona"))
        verifica(app.testo("Scansione non salvata"))
        verifica(app.pulsante("Scarta"))
        tocca(app.pulsante("Riprova"))
        verifica(app.pulsante("Conferma bolletta"))
    }

    func testPiuElementiDaCompletareSiScelgonoDallElenco() {
        let app = avvia(["-archivioDiProva", UUID().uuidString, "-fileDiProva", "pdf"])
        for _ in 1...2 {
            tocca(app.pulsante("Aggiungi"))
            tocca(app.pulsante("Importa un file"))
            tocca(app.pulsante("Più tardi"))
        }
        tocca(app.pulsante("2 bollette da completare"))
        tocca(app.pulsante(cheIniziaCon: "Bolletta senza fornitore"))
        tocca(app.pulsante("Apri il documento"))
        verifica(app.pulsante("Condividi"))
        tocca(app.pulsante("Chiudi"))
        verifica(app.pulsante("Conferma bolletta"))
    }

    func testUnImmagineImportataSiApreATuttoSchermo() {
        let app = avvia(["-archivioDiProva", UUID().uuidString, "-fileDiProva", "png"])
        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Importa un file"))
        tocca(app.pulsante("Apri il documento"))
        verifica(app.pulsante("Condividi"))
        tocca(app.pulsante("Chiudi"))
        verifica(app.pulsante("Conferma bolletta"))
    }

    /// Usa il selettore vero, con le foto di esempio del simulatore.
    func testUnaFotoSiSceglieDallaLibreria() {
        let app = avvia(["-archivioDiProva", UUID().uuidString])
        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Scegli una foto"))
        let foto = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        XCTAssertTrue(foto.waitForExistence(timeout: 30), "Nessuna foto. \(schermata)")
        // Il selettore è di un altro processo: XCTest può considerare le sue foto non toccabili.
        foto.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.pulsante("Conferma bolletta").waitForExistence(timeout: 30), schermata)
        tocca(app.pulsante("Più tardi"))
        verifica(app.pulsante("1 bolletta da completare"))
    }

    func testUnFileNonSupportatoNonAggiungeNulla() {
        let app = avvia(["-archivioDiProva", UUID().uuidString, "-fileDiProva", "testo"])
        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Importa un file"))
        verifica(app.testo("Puoi aggiungere solo PDF e immagini."))
        tocca(app.pulsante("Chiudi"))
        verifica(app.testo("Niente da pagare"))
        verificaAssente(app.pulsante("da completare"))
    }

    func testSenzaPermessoPerLaFotocameraRestanoLeAltreStrade() {
        let app = avvia(["-archivioDiProva", UUID().uuidString, "-fotocamera", "negata", "-fileDiProva", "pdf"])
        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Scansiona"))
        verifica(app.testo("Fotocamera non attiva"))
        verifica(app.pulsante("Apri Impostazioni"))
        tocca(app.pulsante("Non ora"))
        tocca(app.pulsante("Importa un file"))
        verifica(app.pulsante("Conferma bolletta"))
    }

    // MARK: Dai dati inventati, dove oggi è l'8 gennaio 2027

    func testSegnarePagataDallaListaSiPuoAnnullare() {
        let app = avvia(["-datiInventati"])
        let segnaPagata = app.pulsante("Segna pagata: Acque Nord")
        tocca(segnaPagata)
        verificaAssente(segnaPagata)

        tocca(app.pulsante("Annulla"))
        verifica(segnaPagata)
    }

    func testUnaRataSiPagaESiRiportaANonPagataDalDettaglio() {
        let app = avvia(["-datiInventati"])
        tocca(app.pulsante(cheIniziaCon: "Condominio, Rata 1 di 3"))
        tocca(app.pulsante("Segna rata 1 pagata"))
        tocca(app.pulsante("Bonifico"))
        tocca(app.pulsante("Conferma il pagamento"))
        verifica(app.pulsante("Segna rata 2 pagata"))

        tocca(app.pulsante("Pagata, bonifico"))
        tocca(app.pulsante("Riporta a non pagata"))
        verifica(app.pulsante("Segna rata 1 pagata"))
    }

    func testUnAddebitoConfermatoRestaNellArchivio() {
        let app = avvia(["-datiInventati"])
        let conferma = app.pulsante("Conferma l'addebito: Assicurazione")
        tocca(conferma)
        verificaAssente(conferma)

        tocca(app.pulsante("Archivio"))
        let riga = app.pulsante(cheIniziaCon: "Assicurazione")
        verifica(riga)
        XCTAssertTrue(riga.label.contains("Pagata il 8 gennaio 2027"), riga.label)
    }

    func testUnaModificaSiVedeNelDettaglio() {
        let app = avvia(["-datiInventati"])
        tocca(app.pulsante(cheIniziaCon: "Acque Nord"))
        tocca(app.pulsante("Modifica"))
        tocca(app.pulsante("Salute"))
        tocca(app.pulsante("Salva modifiche"))
        verifica(app.pulsante("Modifica"))
        verifica(app.testo(cheContiene: "Salute"))
    }

    func testUnFornitoreSuggeritoProponeLaSuaCategoria() {
        let app = avvia(["-datiInventati"])
        tocca(app.pulsante("Aggiungi"))
        tocca(app.pulsante("Inserisci a mano"))
        let fornitore = app.textFields["Fornitore"]
        scrivi("Bollo", in: fornitore)
        // Etichetta esatta: sotto il modulo c'è anche la riga "Bollo auto, 186,30 €…".
        tocca(app.buttons["Bollo auto"])
        XCTAssertEqual(fornitore.value as? String, "Bollo auto")
        XCTAssertTrue(app.buttons["Auto"].isSelected)
    }

    // MARK: Azioni

    private func avvia(_ argomenti: [String]) -> XCUIApplication {
        // Dopo il primo passo fallito gli altri darebbero solo errori a catena.
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = argomenti + ["-AppleLanguages", "(it)", "-AppleLocale", "it_IT"]
        app.launch()
        return app
    }

    private func tocca(_ elemento: XCUIElement, riga: UInt = #line) {
        verifica(elemento, riga: riga)
        elemento.tap()
    }

    private func scrivi(_ testo: String, in campo: XCUIElement, riga: UInt = #line) {
        tocca(campo, riga: riga)
        campo.typeText(testo)
    }

    private func verifica(_ elemento: XCUIElement, riga: UInt = #line) {
        XCTAssertTrue(elemento.waitForExistence(timeout: 10), "Manca \(elemento). \(schermata)", line: riga)
    }

    private func verificaAssente(_ elemento: XCUIElement, riga: UInt = #line) {
        XCTAssertTrue(elemento.waitForNonExistence(timeout: 10), "C'è ancora \(elemento)", line: riga)
    }

    /// Gli elementi presenti, su una riga sola: nel log della build è l'unico modo di vedere la schermata.
    private var schermata: String {
        XCUIApplication().debugDescription.split(separator: "\n")
            .filter { $0.contains("label:") || $0.contains("TextField") }
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: " ¦ ")
    }
}

private extension XCUIApplication {
    /// Cerca una parte dell'etichetta: le icone possono aggiungervi la propria descrizione.
    func pulsante(_ testo: String) -> XCUIElement {
        buttons.matching(NSPredicate(format: "label CONTAINS %@", testo)).firstMatch
    }

    func pulsante(cheIniziaCon testo: String) -> XCUIElement {
        buttons.matching(NSPredicate(format: "label BEGINSWITH %@", testo)).firstMatch
    }

    func testo(_ testo: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label == %@", testo)).firstMatch
    }

    func testo(cheContiene testo: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label CONTAINS %@", testo)).firstMatch
    }
}
