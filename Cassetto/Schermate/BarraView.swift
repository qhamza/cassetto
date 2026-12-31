import SwiftUI

/// Le schede e il pulsante + separato, in basso in tutte le schermate principali.
struct BarraView: View {
    @Binding var scheda: Scheda
    let aggiungi: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(Scheda.allCases, id: \.self) { voce in
                    Button { scheda = voce } label: { etichetta(voce) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(voce == scheda ? .isSelected : [])
                        .accessibilityShowsLargeContentViewer {
                            Label(voce.titolo, systemImage: voce.simbolo)
                        }
                }
            }
            .padding(4)
            .background(.white, in: .capsule)
            .shadow(color: .testo.opacity(0.16), radius: 12, y: 6)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Schede")

            Button(action: aggiungi) {
                Image(systemName: "plus")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
                    .background(Color.accento, in: .circle)
                    .shadow(color: .accento.opacity(0.35), radius: 12, y: 6)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Aggiungi una bolletta")
            .accessibilityShowsLargeContentViewer {
                Label("Aggiungi", systemImage: "plus")
            }
        }
        // Come le barre di sistema: oltre questa misura il testo si legge tenendo premuto.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func etichetta(_ voce: Scheda) -> some View {
        VStack(spacing: 2) {
            Image(systemName: voce.simbolo).font(.title3)
            Text(voce.titolo).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 56)
        .foregroundStyle(voce == scheda ? Color.accento : .testoSecondario)
        .background(voce == scheda ? Color.accentoTenue : .clear, in: .capsule)
        .contentShape(.capsule)
    }
}
