import SwiftUI

extension Color {
    static let accento = Color(esadecimale: 0x0B5563)
    static let accentoTenue = Color(esadecimale: 0xDCE9EB)
    static let accentoSuScuro = Color(esadecimale: 0x9FE0EC)
    static let scaduto = Color(esadecimale: 0xA63A12)
    static let sfondo = Color(esadecimale: 0xEEF2F3)
    static let testo = Color(esadecimale: 0x10252B)
    static let testoSecondario = Color(esadecimale: 0x50636A)
    static let bordo = Color(esadecimale: 0xD9E1E3)

    private init(esadecimale valore: UInt32) {
        self.init(
            red: Double(valore >> 16 & 0xFF) / 255,
            green: Double(valore >> 8 & 0xFF) / 255,
            blue: Double(valore & 0xFF) / 255
        )
    }
}

/// Il pulsante principale in fondo a una schermata.
struct StilePrincipale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.vertical, 16)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .background(Color.accento, in: .rect(cornerRadius: 28))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension Binding where Value == Giorno {
    /// Lo stesso giorno nella forma richiesta dai calendari di sistema.
    var istante: Binding<Date> {
        Binding<Date> {
            wrappedValue.istante(in: .delTelefono)
        } set: {
            wrappedValue = Giorno($0, in: .delTelefono)
        }
    }
}

/// Due righe a sinistra e due a destra; con il testo molto grande vanno tutte una sotto l'altra.
struct RigaDoppia: View {
    let titolo: String
    let sottotitolo: String
    var valore: String?
    let stato: String
    let inEvidenza: Bool

    @Environment(\.dynamicTypeSize) private var dimensione

    var body: some View {
        let grande = dimensione.isAccessibilitySize
        let disposizione = grande
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
        disposizione {
            VStack(alignment: .leading, spacing: 2) {
                Text(titolo).fontWeight(.semibold)
                Text(sottotitolo).font(.footnote).foregroundStyle(Color.testoSecondario)
            }
            .multilineTextAlignment(.leading)
            if !grande { Spacer(minLength: 0) }
            VStack(alignment: grande ? .leading : .trailing, spacing: 2) {
                if let valore { Text(valore).fontWeight(.semibold).monospacedDigit() }
                Text(stato)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(inEvidenza ? Color.accento : .testoSecondario)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
