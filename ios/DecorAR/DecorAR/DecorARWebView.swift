import SwiftUI
import UIKit
import WebKit
import ARKit

struct DecorARWebView: UIViewRepresentable {
    // Mesmo endereço da versão web publicada; não depende de links temporários de branch.
    static let appURL = URL(string: "https://raw.githack.com/LeonardoCorreia08/DecorAR/main/index.html")!

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "decorarNativeAR")

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.backgroundColor = UIColor(red: 10/255, green: 13/255, blue: 16/255, alpha: 1)
        webView.isOpaque = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.uiDelegate = context.coordinator
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView
        webView.load(URLRequest(url: Self.appURL))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler, WKUIDelegate, WKNavigationDelegate {
        weak var webView: WKWebView?

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == "decorarNativeAR",
                  let body = message.body as? [String: Any],
                  body["action"] as? String == "startMeasurement" else {
                return
            }

            DispatchQueue.main.async { [weak self] in
                self?.presentMeasurement()
            }
        }

        private func presentMeasurement() {
            guard let webView,
                  let presenter = topViewController(from: webView) else {
                sendError("Não foi possível abrir a medição nativa.")
                return
            }

            guard ARWorldTrackingConfiguration.isSupported else {
                sendError("Este aparelho não oferece rastreamento espacial ARKit.")
                return
            }

            let controller = ARMeasurementViewController()
            controller.onMeasurementComplete = { [weak self, weak controller] result in
                self?.sendMeasurement(result)
                controller?.dismiss(animated: true) {
                    self?.notifyWebMeasurementClosed()
                }
            }
            controller.onCancel = { [weak self, weak controller] in
                controller?.dismiss(animated: true) {
                    self?.notifyWebMeasurementClosed()
                }
            }

            controller.modalPresentationStyle = .fullScreen
            presenter.present(controller, animated: true)
        }

        private func topViewController(from view: UIView) -> UIViewController? {
            var responder: UIResponder? = view
            while let current = responder {
                if let controller = current as? UIViewController {
                    var top = controller
                    while let presented = top.presentedViewController {
                        top = presented
                    }
                    return top
                }
                responder = current.next
            }
            return view.window?.rootViewController
        }

        private func sendMeasurement(_ result: ARMeasurementResult) {
            let payload: [String: Any] = [
                "width": result.width,
                "height": result.height,
                "area": result.area,
                "angle": result.angle
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload),
                  let json = String(data: data, encoding: .utf8) else {
                sendError("Não foi possível preparar os valores medidos.")
                return
            }

            webView?.evaluateJavaScript(
                "window.DecorARNative?.onMeasurementResult && window.DecorARNative.onMeasurementResult(\(json));"
            )
        }

        private func sendError(_ message: String) {
            guard let data = try? JSONSerialization.data(withJSONObject: [message]),
                  let json = String(data: data, encoding: .utf8) else { return }
            let value = String(json.dropFirst().dropLast())
            webView?.evaluateJavaScript(
                "window.DecorARNative?.onMeasurementError && window.DecorARNative.onMeasurementError(\(value));"
            )
        }

        private func notifyWebMeasurementClosed() {
            webView?.evaluateJavaScript(
                "window.DecorARNative?.onMeasurementClosed && window.DecorARNative.onMeasurementClosed();"
            )
        }

        @available(iOS 15.0, *)
        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            decisionHandler(.grant)
        }
    }
}
