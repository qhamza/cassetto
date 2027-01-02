#if DEBUG
import UIKit

/// Documenti generati al volo per i test e gli screenshot: nel repository non entra nessun file.
@MainActor
enum DocumentiInventati {
    /// Una pagina bianca con qualche riga di testo.
    static func pagina(_ numero: Int, lati: CGSize = CGSize(width: 620, height: 877)) -> UIImage {
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        formato.opaque = true
        return UIGraphicsImageRenderer(size: lati, format: formato).image { contesto in
            UIColor.white.setFill()
            contesto.fill(CGRect(origin: .zero, size: lati))
            scrivi(numero, lati: lati)
        }
    }

    static func pdf(pagine: Int, password: String? = nil) -> Data {
        let formato = UIGraphicsPDFRendererFormat()
        if let password {
            formato.documentInfo = [
                kCGPDFContextUserPassword as String: password,
                kCGPDFContextOwnerPassword as String: password,
            ]
        }
        let foglio = CGRect(x: 0, y: 0, width: 595, height: 842)
        return UIGraphicsPDFRenderer(bounds: foglio, format: formato).pdfData { contesto in
            for numero in 1...pagine {
                contesto.beginPage()
                scrivi(numero, lati: foglio.size)
            }
        }
    }

    private static func scrivi(_ numero: Int, lati: CGSize) {
        let margine = lati.width / 10
        UIColor(red: 0.04, green: 0.33, blue: 0.39, alpha: 1).setFill()
        UIRectFill(CGRect(x: margine, y: margine, width: lati.width / 4, height: margine / 3))
        let testo = "Energia Prova\nBolletta inventata\nPagina \(numero)"
        (testo as NSString).draw(
            in: CGRect(x: margine, y: margine * 2, width: lati.width - margine * 2, height: lati.height - margine * 3),
            withAttributes: [.font: UIFont.systemFont(ofSize: margine / 2), .foregroundColor: UIColor.black]
        )
    }
}

/// Ciò che nei test dell'interfaccia sostituisce lo scanner e il selettore dei file, che il simulatore
/// non ha o non sa comandare. Da lì in poi il codice è quello vero.
@MainActor
enum ArriviDiProva {
    /// Con `-scansioneGuasta YES` il primo salvataggio della scansione non riesce.
    private static var guasta = UserDefaults.standard.bool(forKey: "scansioneGuasta")

    /// Con `-scansioneDiProva <pagine>`.
    static var scansione: Scansione? {
        let pagine = UserDefaults.standard.integer(forKey: "scansioneDiProva")
        guard pagine > 0 else { return nil }
        return Scansione(pagine: pagine) { indice in
            if guasta {
                guasta = false
                return UIImage()
            }
            return DocumentiInventati.pagina(indice + 1)
        }
    }

    /// Con `-fileDiProva pdf`, `-fileDiProva png` oppure `-fileDiProva testo`.
    static var file: URL? {
        guard let tipo = UserDefaults.standard.string(forKey: "fileDiProva") else { return nil }
        let file = URL.temporaryDirectory.appending(path: "arrivo.\(tipo)")
        let dati: Data? = switch tipo {
        case "pdf": DocumentiInventati.pdf(pagine: 2)
        case "png": DocumentiInventati.pagina(1).pngData()
        default: Data("Solo testo".utf8)
        }
        try? dati?.write(to: file)
        return file
    }
}
#endif
