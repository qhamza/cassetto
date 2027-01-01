import SwiftUI

/// Voci di un elenco da toccare; al massimo una è scelta, e toccandola di nuovo si toglie.
struct SceltaView<Voce: Hashable>: View {
    let titolo: String
    let voci: [Voce]
    let nome: (Voce) -> String
    @Binding var scelta: Voce?

    @ScaledMetric private var larghezza = 100

    init(_ titolo: String, voci: [Voce], scelta: Binding<Voce?>, nome: @escaping (Voce) -> String) {
        self.titolo = titolo
        self.voci = voci
        self.nome = nome
        _scelta = scelta
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titolo)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.testoSecondario)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: larghezza), spacing: 8)], spacing: 8) {
                ForEach(voci, id: \.self) { voce in
                    let attiva = scelta == voce
                    Button { scelta = attiva ? nil : voce } label: {
                        HStack(spacing: 6) {
                            if attiva { Image(systemName: "checkmark").accessibilityHidden(true) }
                            Text(nome(voce)).lineLimit(1).minimumScaleFactor(0.7)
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
}
