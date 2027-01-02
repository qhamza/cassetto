import AVFoundation
import SwiftUI
import VisionKit

/// Se si può scansionare, chiedendo il permesso la prima volta.
enum Fotocamera {
    case pronta, negata, assente

    @MainActor
    static func verifica() async -> Fotocamera {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "fotocamera") == "negata" { return .negata }
        #endif
        guard VNDocumentCameraViewController.isSupported else { return .assente }
        return await AVCaptureDevice.requestAccess(for: .video) ? .pronta : .negata
    }
}

/// Lo scanner di documenti di sistema.
struct ScansioneView: UIViewControllerRepresentable {
    /// Le pagine scansionate, un errore, oppure `nil` se la persona ha annullato.
    let fine: (Result<Scansione, any Error>?) -> Void

    func makeCoordinator() -> Coordinatore { Coordinatore(fine: fine) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: VNDocumentCameraViewController, context: Context) {}

    @MainActor
    final class Coordinatore: NSObject, @preconcurrency VNDocumentCameraViewControllerDelegate {
        private let fine: (Result<Scansione, any Error>?) -> Void

        init(fine: @escaping (Result<Scansione, any Error>?) -> Void) {
            self.fine = fine
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan
        ) {
            fine(.success(Scansione(pagine: scan.pageCount) { scan.imageOfPage(at: $0) }))
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            fine(nil)
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController, didFailWithError error: any Error
        ) {
            fine(.failure(error))
        }
    }
}
