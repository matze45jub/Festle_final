import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    let htmlFileName: String
    var onNavigateToOrders: (() -> Void)?
    var onSaveOrder: (([String: Any]) -> Void)?
    @Binding var isPaymentCompleted: Bool
    @Binding var webViewRef: WKWebView? // Binding für Referenz

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        
        webView.configuration.userContentController.add(context.coordinator, name: "triggerPrint")
        webView.configuration.userContentController.add(context.coordinator, name: "navigateToOrders")
        webView.configuration.userContentController.add(context.coordinator, name: "onSaveOrder")

        if let filePath = Bundle.main.path(forResource: htmlFileName, ofType: "html") {
               let url = URL(fileURLWithPath: filePath)
               webView.loadFileURL(url, allowingReadAccessTo: url)
           }
           
           DispatchQueue.main.async {
               self.webViewRef = webView
           }
           
           return webView
       }

       func updateUIView(_ uiView: WKWebView, context: Context) {}

       func makeCoordinator() -> Coordinator {
           Coordinator(
               onNavigateToOrders: onNavigateToOrders,
               onSaveOrder: onSaveOrder,
               isPaymentCompleted: $isPaymentCompleted
           )
       }
    class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var onNavigateToOrders: (() -> Void)?
        var onSaveOrder: (([String: Any]) -> Void)?
        @Binding var isPaymentCompleted: Bool

        init(
            onNavigateToOrders: (() -> Void)?,
            onSaveOrder: (([String: Any]) -> Void)?,
            isPaymentCompleted: Binding<Bool>
        ) {
            self.onNavigateToOrders = onNavigateToOrders
            self.onSaveOrder = onSaveOrder
            self._isPaymentCompleted = isPaymentCompleted
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            switch message.name {
            case "navigateToOrders":
                onNavigateToOrders?()
            case "onSaveOrder" where message.body is [String: Any]:
                onSaveOrder?(message.body as! [String: Any])
            case "triggerPrint":
                print("🖨️ Druckbefehl empfangen")
                // Verzögerung für vollständiges Laden
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.printNativeReceipt(webView: message.webView)
                }

            default:
                break
            }
        }

        private func printNativeReceipt(webView: WKWebView?) {
            guard let webView = webView else { return }
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "dd.MM.yyyy HH:mm:ss"
            let dateString = dateFormatter.string(from: Date())

            webView.evaluateJavaScript("document.getElementById('orderTable').outerHTML") { (html, error) in
                guard let htmlContent = html as? String, error == nil else {
                    print("HTML-Export fehlgeschlagen:", error?.localizedDescription ?? "Unbekannter Fehler")
                    return
                }
                let thermalCSS = """
                <style>
                body { font-family: Arial, sans-serif; font-size: 11px; }
                table { width: 100%; border-collapse: collapse; }
                th, td { border: 1px solid #ccc; padding: 4px; text-align: left; }
                </style>
                """
                let styledHTML = """
                \(thermalCSS)
                <h3>Bestellung vom \(dateString)</h3>
                \(htmlContent)
                """
                let printController = UIPrintInteractionController.shared
                let printInfo = UIPrintInfo(dictionary: nil)
                printInfo.jobName = "Kassenbon"
                printInfo.outputType = .general
                let formatter = UIMarkupTextPrintFormatter(markupText: styledHTML)
                formatter.perPageContentInsets = UIEdgeInsets(top: 15, left: 15, bottom: 15, right: 15)
                printController.printInfo = printInfo
                printController.printFormatter = formatter
                printController.present(animated: true) { (_, completed, error) in
                    if completed {
                        print("Druck erfolgreich")
                    } else if let error = error {
                        print("Druckfehler:", error.localizedDescription)
                    }
                }
            }
        }
    }
}
