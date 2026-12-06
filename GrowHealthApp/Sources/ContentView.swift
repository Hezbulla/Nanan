import SwiftUI
import WebKit

struct ContentView: View {
    @StateObject private var hkManager = HealthKitManager()

    var body: some View {
        HealthWebView(hkManager: hkManager)
            .ignoresSafeArea(.container, edges: .bottom)
            .background(Color.black)
    }
}

struct HealthWebView: UIViewRepresentable {
    let hkManager: HealthKitManager

    func makeCoordinator() -> Coordinator {
        Coordinator(hkManager: hkManager)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "syncWatch")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView

        if let url = Bundle.main.url(forResource: "grow_health_prototype", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let hkManager: HealthKitManager
        weak var webView: WKWebView?

        init(hkManager: HealthKitManager) {
            self.hkManager = hkManager
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            syncToWeb()
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "syncWatch" {
                syncToWeb()
            }
        }

        private func syncToWeb() {
            hkManager.requestAuthorizationAndFetch { [weak self] payload in
                guard let data = try? JSONSerialization.data(withJSONObject: payload),
                      let json = String(data: data, encoding: .utf8) else { return }
                DispatchQueue.main.async {
                    self?.webView?.evaluateJavaScript("window.receiveHealthKitData && window.receiveHealthKitData(\(json));")
                }
            }
        }
    }
}
