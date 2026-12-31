import SwiftUI

/// Inserimento a mano di una Bolletta, oppure modifica di una esistente.
struct ModuloBollettaView: View {
    private enum Campo: Hashable {
        case fornitore, importo, periodo, numero, note
    }

    let archivio: Archivio
    private let esistente: Bolletta.ID?
    private let iniziale: ModuloBolletta

    @State private var modulo: ModuloBolletta
    /// La Categoria del Fornitore si propone solo finché la persona non ne sceglie una.
    @State private var categoriaScelta: Bool
    /// Dopo il primo tentativo di salvataggio i problemi restano in vista finché non sono corretti.
    @State private var tentato = false
    @State private var posizione = ScrollPosition()
    @State private var calendarioAperto = false
    @State private var erroreDiSalvataggio = false
    @State private var confermaChiusura = false
    @FocusState private var campo: Campo?
    @ScaledMetric private var larghezzaCategoria = 100
    @Environment(\.dismiss) private var chiudi

    init(archivio: Archivio, modifica esistente: Bolletta.ID? = nil) {
        self.archivio = archivio
        self.esistente = esistente
        let iniziale = esistente.flatMap { archivio.modulo(di: $0) } ?? ModuloBolletta()
        self.iniziale = iniziale
        _modulo = State(initialValue: iniziale)
        _categoriaScelta = State(initialValue: iniziale.categoria != nil)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    fornitore
                    casella("Importo in euro", problemi: [.importoMancante, .importoNonValido]) {
                        TextField("Importo in euro", text: $modulo.importo, prompt: Text("0,00"))
                            .keyboardType(.decimalPad)
                            .focused($campo, equals: .importo)
                    }
                    scadenza
                    categoria
                    casella("Periodo (facoltativo)") {
                        TextField("Periodo, facoltativo", text: $modulo.periodo, prompt: Text("Gennaio e febbraio"))
                            .focused($campo, equals: .periodo)
                    }
                    casella("Numero (facoltativo)") {
                        TextField("Numero, facoltativo", text: $modulo.numero, prompt: Text(""))
                            .autocorrectionDisabled()
                            .focused($campo, equals: .numero)
                    }
                    casella("Note (facoltative)") {
                        TextField("Note, facoltative", text: $modulo.note, prompt: Text(""), axis: .vertical)
                            .lineLimit(2...)
                            .focused($campo, equals: .note)
                    }
                }
                .padding(20)
            }
            .scrollPosition($posizione)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.sfondo)
            .safeAreaInset(edge: .bottom) {
                Button(esistente == nil ? "Salva bolletta" : "Salva modifiche", action: salva)
                    .buttonStyle(StilePrincipale())
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
            }
            .navigationTitle(esistente == nil ? "Nuova bolletta" : "Modifica bolletta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") {
                        if modulo == iniziale { chiudi() } else { confermaChiusura = true }
                    }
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
        .interactiveDismissDisabled(modulo != iniziale)
        .alert("Bolletta non salvata", isPresented: $erroreDiSalvataggio) {
        } message: {
            Text("I dati che hai scritto sono ancora qui. Riprova.")
        }
    }

    private var problemi: Set<ModuloNonValido.Problema> {
        tentato ? modulo.problemi : []
    }

    private var fornitore: some View {
        VStack(alignment: .leading, spacing: 8) {
            casella("Fornitore", problemi: [.fornitoreMancante]) {
                TextField("Fornitore", text: $modulo.fornitore, prompt: Text("Chi chiede il pagamento"))
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .focused($campo, equals: .fornitore)
                    .submitLabel(.next)
                    .onSubmit { campo = .importo }
                    .onChange(of: modulo.fornitore) {
                        guard !categoriaScelta else { return }
                        modulo.categoria = archivio.categoriaProposta(perFornitore: modulo.fornitore)
                    }
            }
            if campo == .fornitore {
                ForEach(archivio.fornitoriSuggeriti(per: modulo.fornitore).prefix(3), id: \.self) { nome in
                    Button {
                        modulo.fornitore = nome
                        campo = .importo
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

    private var scadenza: some View {
        casella("Scadenza", problemi: [.scadenzaMancante]) {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    campo = nil
                    withAnimation { calendarioAperto.toggle() }
                } label: {
                    HStack {
                        Text(modulo.scadenza?.conGiornoDellaSettimana ?? "Scegli il giorno")
                            .foregroundStyle(modulo.scadenza == nil ? Color.testoSecondario : .testo)
                        Spacer()
                        Image(systemName: "calendar").foregroundStyle(Color.accento)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Scadenza")
                .accessibilityValue(modulo.scadenza?.conGiornoDellaSettimana ?? "Non scelta")
                .accessibilityHint(calendarioAperto ? "Chiude il calendario" : "Apre il calendario")

                if calendarioAperto {
                    if modulo.scadenza == nil {
                        // Il calendario mostra oggi già selezionato, e toccarlo non lo sceglie.
                        Button("Scade oggi") { modulo.scadenza = archivio.oggi }
                            .foregroundStyle(Color.accento)
                            .frame(minHeight: 44)
                    }
                    DatePicker("Scadenza", selection: dataScadenza, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .environment(\.calendar, .delTelefono)
                }
            }
        }
    }

    private var dataScadenza: Binding<Date> {
        Binding {
            (modulo.scadenza ?? archivio.oggi).istante(in: .delTelefono)
        } set: {
            modulo.scadenza = Giorno($0, in: .delTelefono)
        }
    }

    private var categoria: some View {
        VStack(alignment: .leading, spacing: 6) {
            titolo("Categoria (facoltativa)").accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: larghezzaCategoria), spacing: 8)], spacing: 8) {
                ForEach(Categoria.allCases, id: \.self) { voce in
                    let attiva = modulo.categoria == voce
                    Button {
                        categoriaScelta = true
                        modulo.categoria = attiva ? nil : voce
                    } label: {
                        HStack(spacing: 6) {
                            if attiva { Image(systemName: "checkmark").accessibilityHidden(true) }
                            Text(voce.nome).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(attiva ? Color.white : .testo)
                        .background(attiva ? Color.accento : .white, in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(attiva ? .isSelected : [])
                }
            }
        }
    }

    /// Un campo con il titolo sopra e, se serve, che cosa correggere sotto.
    private func casella(
        _ nome: String, problemi possibili: [ModuloNonValido.Problema] = [], @ViewBuilder contenuto: () -> some View
    ) -> some View {
        let problema = possibili.first(where: problemi.contains)
        return VStack(alignment: .leading, spacing: 4) {
            titolo(nome).accessibilityHidden(true)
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

    private func titolo(_ testo: String) -> some View {
        Text(testo).font(.footnote.weight(.semibold)).foregroundStyle(Color.testoSecondario)
    }

    private func salva() {
        do {
            if let esistente {
                try archivio.modifica(esistente, con: modulo)
            } else {
                try archivio.salva(modulo)
            }
            chiudi()
        } catch let errore as ModuloNonValido {
            tentato = true
            // I campi obbligatori sono in cima.
            campo = nil
            withAnimation { posizione.scrollTo(edge: .top) }
            let messaggi = ModuloNonValido.Problema.allCases.filter(errore.problemi.contains).map(\.messaggio)
            AccessibilityNotification.Announcement(messaggi.joined(separator: " ")).post()
        } catch {
            erroreDiSalvataggio = true
        }
    }
}
