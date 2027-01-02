import SwiftUI

/// Inserimento a mano di una Bolletta, modifica di una esistente o conferma dei dati di un elemento Da completare.
struct ModuloBollettaView: View {
    private enum Campo: Hashable {
        case fornitore, importo(ModuloRata.ID), periodo, numero, note
    }

    private enum Scopo {
        case nuova
        case modifica(Bolletta.ID)
        case completa(DaCompletare)
    }

    let archivio: Archivio
    private let scopo: Scopo

    /// Com'era il modulo all'apertura, per sapere se c'è qualcosa da perdere.
    @State private var iniziale: ModuloBolletta
    @State private var modulo: ModuloBolletta
    /// La Categoria del Fornitore si propone solo finché la persona non ne sceglie una.
    @State private var categoriaScelta: Bool
    /// Dopo il primo tentativo di salvataggio i problemi restano in vista finché non sono corretti.
    @State private var tentato = false
    /// La Rata di cui si sta scegliendo la scadenza.
    @State private var calendarioAperto: ModuloRata.ID?
    /// Una Rata già Pagata da togliere solo dopo la conferma.
    @State private var daConfermare: ModuloRata.ID?
    @State private var erroreDiSalvataggio = false
    @State private var confermaChiusura = false
    @State private var originaleAperto: Originale?
    @FocusState private var campo: Campo?
    @Environment(\.dismiss) private var chiudi

    init(archivio: Archivio) {
        self.init(archivio: archivio, scopo: .nuova, iniziale: ModuloBolletta())
    }

    init(archivio: Archivio, modifica id: Bolletta.ID) {
        self.init(archivio: archivio, scopo: .modifica(id), iniziale: archivio.modulo(di: id) ?? ModuloBolletta())
    }

    init(archivio: Archivio, completa elemento: DaCompletare) {
        self.init(archivio: archivio, scopo: .completa(elemento), iniziale: elemento.modulo)
    }

    private init(archivio: Archivio, scopo: Scopo, iniziale: ModuloBolletta) {
        self.archivio = archivio
        self.scopo = scopo
        _iniziale = State(initialValue: iniziale)
        _modulo = State(initialValue: iniziale)
        _categoriaScelta = State(initialValue: iniziale.categoria != nil)
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { scorrimento in
                campi(scorrimento)
            }
        }
        .interactiveDismissDisabled(modulo != iniziale)
        .fullScreenCover(item: $originaleAperto) { originale in
            OriginaleView(originale: originale, nome: modulo.fornitore)
        }
        .alert("Bolletta non salvata", isPresented: $erroreDiSalvataggio) {
            Button("OK") {}
            if case .completa = scopo {
                // Anche se i dati non si salvano, l'elemento e il suo Originale ci sono già.
                Button("Esci senza salvare i dati", role: .destructive) { chiudi() }
            }
        } message: {
            Text("I dati che hai scritto sono ancora qui. Riprova.")
        }
        .alert(
            "Togliere una rata già pagata?",
            isPresented: Binding { daConfermare != nil } set: { if !$0 { daConfermare = nil } },
            presenting: daConfermare
        ) { id in
            Button("Togli", role: .destructive) { togli(id) }
            Button("Annulla", role: .cancel) {}
        } message: { _ in
            Text("Salvando si perde anche la data del pagamento.")
        }
    }

    private func campi(_ scorrimento: ScrollViewProxy) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if case .completa(let elemento) = scopo, let originale = elemento.originale {
                    documento(originale)
                }
                fornitore.id(Campo.fornitore)
                rate
                Toggle(isOn: $modulo.addebitoAutomatico) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Addebito automatico").fontWeight(.semibold)
                        Text("Alla scadenza ti chiedo se è avvenuto.")
                            .font(.footnote)
                            .foregroundStyle(Color.testoSecondario)
                    }
                }
                .tint(.accento)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(.white, in: .rect(cornerRadius: 14))
                SceltaView(
                    "Categoria (facoltativa)", voci: Categoria.allCases, scelta: categoria, nome: \.nome
                )
                casella("Periodo (facoltativo)") {
                    TextField("Periodo, facoltativo", text: $modulo.periodo, prompt: Text("Gennaio e febbraio"))
                        .accessibilityLabel("Periodo, facoltativo")
                        .focused($campo, equals: .periodo)
                }
                casella("Numero (facoltativo)") {
                    TextField("Numero, facoltativo", text: $modulo.numero, prompt: Text(""))
                        .accessibilityLabel("Numero, facoltativo")
                        .autocorrectionDisabled()
                        .focused($campo, equals: .numero)
                }
                casella("Note (facoltative)") {
                    TextField("Note, facoltative", text: $modulo.note, prompt: Text(""), axis: .vertical)
                        .accessibilityLabel("Note, facoltative")
                        .lineLimit(2...)
                        .focused($campo, equals: .note)
                }
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.sfondo)
        .safeAreaInset(edge: .bottom) {
            Button(azione) { salva(scorrimento) }
                .buttonStyle(StilePrincipale())
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
        }
        .navigationTitle(titolo)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(uscita) { esci() }
                .confirmationDialog(
                    "Scartare i dati inseriti?", isPresented: $confermaChiusura, titleVisibility: .visible
                ) {
                    Button("Scarta", role: .destructive) { chiudi() }
                    Button("Continua a scrivere", role: .cancel) {}
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Fine") { campo = nil }
            }
        }
    }

    private var titolo: String {
        switch scopo {
        case .nuova: "Nuova bolletta"
        case .modifica: "Modifica bolletta"
        case .completa: "Controlla i dati"
        }
    }

    private var azione: String {
        switch scopo {
        case .nuova: "Salva bolletta"
        case .modifica: "Salva modifiche"
        case .completa: "Conferma bolletta"
        }
    }

    private var uscita: String {
        if case .completa = scopo { "Più tardi" } else { "Annulla" }
    }

    private func esci() {
        if modulo == iniziale {
            chiudi()
        } else if case .completa(let elemento) = scopo {
            do {
                try archivio.completaPiuTardi(elemento.id, con: modulo)
                chiudi()
            } catch {
                erroreDiSalvataggio = true
            }
        } else {
            confermaChiusura = true
        }
    }

    /// L'Originale da tenere sott'occhio mentre si scrivono i dati.
    private func documento(_ originale: Originale) -> some View {
        Button {
            campo = nil
            originaleAperto = originale
        } label: {
            HStack(spacing: 16) {
                MiniaturaView(originale: originale, larghezza: 84, altezza: 112)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Il documento è già al sicuro. Conferma i dati ora o più tardi.")
                        .font(.subheadline)
                        .foregroundStyle(Color.testoSecondario)
                    Text("Apri il documento").font(.subheadline.weight(.semibold)).foregroundStyle(Color.accento)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var fornitore: some View {
        VStack(alignment: .leading, spacing: 8) {
            let manca = tentato && modulo.problemi.contains(.fornitoreMancante)
            casella("Fornitore", problema: manca ? .fornitoreMancante : nil) {
                TextField("Fornitore", text: $modulo.fornitore, prompt: Text("Chi chiede il pagamento"))
                    // Con un prompt il titolo non basta: senza etichetta il campo resta senza nome.
                    .accessibilityLabel("Fornitore")
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .focused($campo, equals: .fornitore)
                    .submitLabel(.next)
                    .onSubmit { campo = primoImporto }
                    .onChange(of: modulo.fornitore) {
                        guard !categoriaScelta else { return }
                        modulo.categoria = archivio.categoriaProposta(perFornitore: modulo.fornitore)
                    }
            }
            if campo == .fornitore {
                ForEach(archivio.fornitoriSuggeriti(per: modulo.fornitore).prefix(3), id: \.self) { nome in
                    Button {
                        modulo.fornitore = nome
                        campo = primoImporto
                    } label: {
                        Label(nome, systemImage: "clock.arrow.circlepath")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .padding(.horizontal, 14)
                            .background(Color.accentoTenue, in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Fornitore già usato")
                }
            }
        }
    }

    private var primoImporto: Campo? {
        modulo.rate.first.map { .importo($0.id) }
    }

    @ViewBuilder
    private var rate: some View {
        ForEach(Array(modulo.rate.enumerated()), id: \.element.id) { indice, rata in
            VStack(alignment: .leading, spacing: 16) {
                if modulo.rate.count > 1 {
                    HStack {
                        Text("Rata \(indice + 1)").font(.headline).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button("Togli") {
                            if pagata(rata.id) { daConfermare = rata.id } else { togli(rata.id) }
                        }
                            .foregroundStyle(Color.scaduto)
                            .frame(minWidth: 44, minHeight: 44)
                            .accessibilityLabel("Togli la rata \(indice + 1)")
                    }
                }
                importo(rata)
                scadenza(rata)
            }
            .id(rata.id)
        }
        if modulo.rate.count > 1, let totale = modulo.totale {
            HStack {
                Text("Totale delle rate").foregroundStyle(Color.testoSecondario)
                Spacer()
                Text(totale.inEuro).fontWeight(.semibold).monospacedDigit()
            }
            .accessibilityElement(children: .combine)
        }
        Button {
            campo = nil
            let nuova = ModuloRata()
            withAnimation { modulo.rate.append(nuova) }
        } label: {
            Label(modulo.rate.count > 1 ? "Aggiungi una rata" : "Dividi in rate", systemImage: "plus")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.accento)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Color.accentoTenue, in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private func pagata(_ id: ModuloRata.ID) -> Bool {
        guard case .modifica(let bolletta) = scopo else { return false }
        return archivio.bolletta(bolletta)?.rate.first { $0.id == id }?.pagataIl != nil
    }

    private func togli(_ id: ModuloRata.ID) {
        campo = nil
        withAnimation { modulo.rate.removeAll { $0.id == id } }
    }

    /// Un campo di una Rata, cercata ogni volta: la Rata può essere stata tolta mentre il campo si chiude.
    private func legame<Valore>(
        _ rata: ModuloRata, _ campo: WritableKeyPath<ModuloRata, Valore> & Sendable
    ) -> Binding<Valore> {
        Binding {
            (modulo.rate.first { $0.id == rata.id } ?? rata)[keyPath: campo]
        } set: { valore in
            guard let indice = modulo.rate.firstIndex(where: { $0.id == rata.id }) else { return }
            modulo.rate[indice][keyPath: campo] = valore
        }
    }

    private func problema(_ rata: ModuloRata, tra possibili: [ModuloNonValido.Problema]) -> ModuloNonValido.Problema? {
        tentato ? possibili.first(where: rata.problemi.contains) : nil
    }

    private func importo(_ rata: ModuloRata) -> some View {
        casella("Importo in euro", problema: problema(rata, tra: [.importoMancante, .importoNonValido])) {
            TextField("Importo in euro", text: legame(rata, \.importo), prompt: Text("0,00"))
                .accessibilityLabel("Importo in euro")
                .keyboardType(.decimalPad)
                .focused($campo, equals: .importo(rata.id))
        }
    }

    private func scadenza(_ rata: ModuloRata) -> some View {
        let aperto = calendarioAperto == rata.id
        let scadenza = legame(rata, \.scadenza)
        return casella("Scadenza", problema: problema(rata, tra: [.scadenzaMancante])) {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    campo = nil
                    withAnimation { calendarioAperto = aperto ? nil : rata.id }
                } label: {
                    HStack {
                        Text(rata.scadenza?.conGiornoDellaSettimana ?? "Scegli il giorno")
                            .foregroundStyle(rata.scadenza == nil ? Color.testoSecondario : .testo)
                        Spacer()
                        Image(systemName: "calendar").foregroundStyle(Color.accento)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Scadenza")
                .accessibilityValue(rata.scadenza?.conGiornoDellaSettimana ?? "Non scelta")
                .accessibilityHint(aperto ? "Chiude il calendario" : "Apre il calendario")

                if aperto {
                    if rata.scadenza == nil {
                        // Il calendario mostra oggi già selezionato, e toccarlo non lo sceglie.
                        Button("Scade oggi") { scadenza.wrappedValue = archivio.oggi }
                            .foregroundStyle(Color.accento)
                            .frame(minHeight: 44)
                    }
                    DatePicker("Scadenza", selection: istante(scadenza), displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .environment(\.calendar, .delTelefono)
                }
            }
        }
    }

    private func istante(_ scadenza: Binding<Giorno?>) -> Binding<Date> {
        let giorno = Binding<Giorno> {
            scadenza.wrappedValue ?? archivio.oggi
        } set: {
            scadenza.wrappedValue = $0
        }
        return giorno.istante
    }

    private var categoria: Binding<Categoria?> {
        Binding {
            modulo.categoria
        } set: {
            categoriaScelta = true
            modulo.categoria = $0
        }
    }

    /// Un campo con il titolo sopra e, se serve, che cosa correggere sotto.
    private func casella(
        _ nome: String, problema: ModuloNonValido.Problema? = nil, @ViewBuilder contenuto: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(nome)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.testoSecondario)
                .accessibilityHidden(true)
            contenuto()
                .font(.body.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .background(.white, in: .rect(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(problema == nil ? Color.bordo : .scaduto, lineWidth: 1.5)
                }
            if let problema {
                Label(problema.messaggio, systemImage: "exclamationmark.circle")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color.scaduto)
            }
        }
    }

    private func salva(_ scorrimento: ScrollViewProxy) {
        do {
            switch scopo {
            case .nuova: try archivio.salva(modulo)
            case .modifica(let id): try archivio.modifica(id, con: modulo)
            case .completa(let elemento): try archivio.conferma(elemento.id, con: modulo)
            }
            chiudi()
        } catch let errore as ModuloNonValido {
            tentato = true
            campo = nil
            withAnimation {
                if errore.problemi.contains(.fornitoreMancante) {
                    scorrimento.scrollTo(Campo.fornitore, anchor: .top)
                } else if let rata = modulo.rate.first(where: { !$0.problemi.isEmpty }) {
                    scorrimento.scrollTo(rata.id, anchor: .top)
                }
            }
            let messaggi = ModuloNonValido.Problema.allCases.filter(errore.problemi.contains).map(\.messaggio)
            AccessibilityNotification.Announcement(messaggi.joined(separator: " ")).post()
        } catch {
            erroreDiSalvataggio = true
        }
    }
}
