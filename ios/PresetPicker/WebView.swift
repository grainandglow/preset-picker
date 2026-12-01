import SwiftUI
import UIKit
import WebKit

/// Shows the bundled Preset Picker page and gives it the native bits a page can't do alone:
/// saving the exported .zip (through the share sheet) and showing alerts.
struct WebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        // Tells webapi.js it runs inside the app (photo picker instead of folders, share the zip).
        config.userContentController.addUserScript(WKUserScript(
            source: "window.PRESETPICKER_IOS = true;",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true))

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        #if DEBUG
        web.isInspectable = true   // Safari ▸ Develop ▸ Simulator, for debugging the page
        #endif

        if let page = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") {
            web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }
        return web
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        private var targets: [ObjectIdentifier: URL] = [:]

        // The export makes a .zip and "downloads" it; turn that into a real download…
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            navigationAction.shouldPerformDownload ? .download : .allow
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
            download.delegate = self
        }

        // …save it to a temporary folder…
        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String) async -> URL? {
            let folder = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString, isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let target = folder.appendingPathComponent(suggestedFilename)
            targets[ObjectIdentifier(download)] = target
            return target
        }

        // …and offer it in the share sheet (Save to Files, AirDrop, …).
        func downloadDidFinish(_ download: WKDownload) {
            guard let file = targets.removeValue(forKey: ObjectIdentifier(download)),
                  let webView = download.webView else { return }
            let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = webView
            sheet.popoverPresentationController?.sourceRect =
                CGRect(x: webView.bounds.midX, y: webView.bounds.midY, width: 1, height: 1)
            topController(of: webView)?.present(sheet, animated: true)
        }

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            targets.removeValue(forKey: ObjectIdentifier(download))
        }

        // alert() from the page, e.g. "No presets chosen".
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo) async {
            await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
                let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in done.resume() })
                if let top = topController(of: webView) {
                    top.present(alert, animated: true)
                } else {
                    done.resume()
                }
            }
        }

        private func topController(of view: UIView) -> UIViewController? {
            var top = view.window?.rootViewController
            while let presented = top?.presentedViewController { top = presented }
            return top
        }
    }
}
