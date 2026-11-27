import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    let htmlFileName: String
    var onNavigateToOrders: (() -> Void)?
    var onSaveOrder: (([String: Any]) -> Void)?

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator

        if let filePath = Bundle.main.path(forResource: htmlFileName, ofType: "html") {
            let url = URL(fileURLWithPath: filePath)
            webView.loadFileURL(url, allowingReadAccessTo: url)
        }

        // Registriere JavaScript-Handler für "navigateToOrders" und "onSaveOrder"
        webView.configuration.userContentController.add(context.coordinator, name: "navigateToOrders")
        webView.configuration.userContentController.add(context.coordinator, name: "onSaveOrder")

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onNavigateToOrders: onNavigateToOrders, onSaveOrder: onSaveOrder)
    }

    class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var onNavigateToOrders: (() -> Void)?
        var onSaveOrder: (([String: Any]) -> Void)?

        init(onNavigateToOrders: (() -> Void)?, onSaveOrder: (([String: Any]) -> Void)?) {
            self.onNavigateToOrders = onNavigateToOrders
            self.onSaveOrder = onSaveOrder
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "navigateToOrders" {
                onNavigateToOrders?()
            } else if message.name == "onSaveOrder", let data = message.body as? [String: Any] {
                onSaveOrder?(data)
            }
        }
    }
}
