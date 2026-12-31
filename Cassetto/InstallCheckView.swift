import SwiftUI

/// Schermata provvisoria della tappa 1: conferma che build e installazione funzionano.
struct InstallCheckView: View {
    let openCount: Int

    private var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
    }

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "archivebox")
                .font(.system(size: 72))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text("Cassetto")
                .font(.largeTitle.bold())
            Text("Installazione riuscita")
                .foregroundStyle(.secondary)
            VStack(spacing: 12) {
                LabeledContent("Build", value: build)
                LabeledContent("iOS", value: UIDevice.current.systemVersion)
                LabeledContent("Aperture", value: "\(openCount)")
            }
            .padding()
            .background(.quaternary, in: .rect(cornerRadius: 18))
        }
        .padding(32)
        .tint(Color(red: 11 / 255, green: 85 / 255, blue: 99 / 255))
    }
}
