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
