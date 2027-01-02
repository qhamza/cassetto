import SwiftUI

struct DaPagareView: View {
    let archivio: Archivio
    let completa: (DaCompletare) -> Void
    let segnaPagata: (DaPagare.Riga) -> Void

    @Environment(\.dynamicTypeSize) private var dimensione

    var body: some View {
        let daPagare = archivio.daPagare
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                intestazione(totale: daPagare.totale)
                if !archivio.daCompletare.isEmpty { avvisoDaCompletare(archivio.daCompletare) }
                ForEach(daPagare.gruppi) { gruppo in
                    sezione(gruppo)
                }
                if daPagare.gruppi.isEmpty {
                    ContentUnavailableView(
                        "Niente da pagare", systemImage: "checkmark.circle",
                        description: Text("Quando arriva una bolletta, aggiungila con il pulsante +.")
                    )
                    .padding(.top, 80)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }

    private func intestazione(totale: Decimal) -> some View {
        let disposizione = dimensione.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .bottom))
        return disposizione {
            Text("Da pagare")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            if !dimensione.isAccessibilitySize { Spacer() }
            VStack(alignment: dimensione.isAccessibilitySize ? .leading : .trailing) {
                Text(archivio.oggi.nomeMese.capitalized)
                    .font(.footnote)
                    .foregroundStyle(Color.testoSecondario)
                Text(totale.inEuro)
                    .font(.title2.bold())
                    .monospacedDigit()
            }
            .accessibilityElement()
            .accessibilityLabel("Totale da pagare di \(archivio.oggi.nomeMese): \(totale.inEuro)")
        }
    }

    /// Con un solo elemento si va dritti alla conferma, altrimenti si sceglie dall'elenco.
    @ViewBuilder
    private func avvisoDaCompletare(_ elementi: [DaCompletare]) -> some View {
        if elementi.count == 1 {
            Button { completa(elementi[0]) } label: { etichettaAvviso("1 bolletta da completare") }
                .buttonStyle(.plain)
        } else {
            NavigationLink(value: Destinazione.daCompletare) {
                etichettaAvviso("\(elementi.count) bollette da completare")
            }
            .buttonStyle(.plain)
        }
    }

    private func etichettaAvviso(_ testo: String) -> some View {
        HStack {
            Text(testo).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right").accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 44)
        .background(Color.accentoTenue, in: .rect(cornerRadius: 14))
        .contentShape(.rect)
    }

    private func sezione(_ gruppo: DaPagare.Gruppo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(gruppo.urgenza.titolo)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(gruppo.urgenza == .scadute ? Color.scaduto : .testoSecondario)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(gruppo.righe) { riga in
                    if riga.id != gruppo.righe.first?.id { Divider().overlay(Color.bordo) }
                    RigaView(riga: riga, urgenza: gruppo.urgenza) { segnaPagata(riga) }
                }
            }
            .background(.white)
            .clipShape(.rect(cornerRadius: 18))
        }
    }
}

private struct RigaView: View {
    let riga: DaPagare.Riga
    let urgenza: DaPagare.Urgenza
    let segnaPagata: () -> Void

    @Environment(\.dynamicTypeSize) private var dimensione

    var body: some View {
        HStack(spacing: 0) {
            NavigationLink(value: Destinazione.bolletta(riga.bolletta)) {
                HStack(spacing: 12) {
                    if !dimensione.isAccessibilitySize { data }
                    dettagli
                }
                .frame(minHeight: 70)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                [riga.fornitore, riga.etichettaRata, riga.rata.importo.inEuro, riga.stato, riga.rata.scadenza.esteso]
                    .compactMap(\.self).joined(separator: ", ")
            )

            Button(action: segnaPagata) {
                Image(systemName: "circle")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(Color.accento)
                    .frame(width: 48, height: 48)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 8)
            .accessibilityLabel(
                "\(riga.chiedeConferma ? "Conferma l'addebito" : "Segna pagata"): "
                    + [riga.fornitore, riga.etichettaRata].compactMap(\.self).joined(separator: ", ")
            )
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var data: some View {
        VStack(spacing: 0) {
            Text("\(riga.rata.scadenza.giorno)").font(.title2.bold()).monospacedDigit()
            Text(riga.rata.scadenza.meseBreve).font(.caption.weight(.semibold))
        }
        .frame(minWidth: 58, maxHeight: .infinity)
        .foregroundStyle(coloreData)
        .background(sfondoData)
    }

    private var dettagli: some View {
        let disposizione = dimensione.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        return disposizione {
            VStack(alignment: .leading, spacing: 2) {
                Text(riga.fornitore).font(.body.weight(.semibold))
                if let rata = riga.etichettaRata {
                    Text(rata).font(.footnote).foregroundStyle(Color.testoSecondario)
                }
                Text(riga.stato)
                    .font(.footnote.weight(riga.chiedeConferma ? .semibold : .regular))
                    .foregroundStyle(riga.chiedeConferma ? Color.accento : .testoSecondario)
                if dimensione.isAccessibilitySize {
                    Text(riga.rata.scadenza.esteso).font(.footnote).foregroundStyle(Color.testoSecondario)
                }
            }
            .multilineTextAlignment(.leading)
            if !dimensione.isAccessibilitySize { Spacer(minLength: 0) }
            Text(riga.rata.importo.inEuro)
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .fixedSize()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .padding(.leading, dimensione.isAccessibilitySize ? 16 : 0)
    }

    private var coloreData: Color {
        switch urgenza {
        case .scadute: .white
        case .prossimi7Giorni: .accento
        case .piuAvanti: .testoSecondario
        }
    }

    private var sfondoData: Color {
        switch urgenza {
        case .scadute: .scaduto
        case .prossimi7Giorni: .accentoTenue
        case .piuAvanti: .sfondo.opacity(0.5)
        }
    }
}
