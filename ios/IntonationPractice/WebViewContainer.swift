import SwiftUI
import WebKit
import UIKit

struct WebViewContainer: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()

        // Serve the bundled "Web" folder from app://intonation/...
        let webRoot = Bundle.main.resourceURL?.appendingPathComponent("Web", isDirectory: true)
        config.setURLSchemeHandler(LocalSchemeHandler(rootDirectory: webRoot),
                                   forURLScheme: LocalSchemeHandler.scheme)

        // Media: inline playback, and let the model audio start from a tap
        // without extra restrictions.
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsPictureInPictureMediaPlayback = false
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.uiDelegate = context.coordinator
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 244.0 / 255.0, green: 246.0 / 255.0, blue: 251.0 / 255.0, alpha: 1)
        #if DEBUG
        if #available(iOS 16.4, *) { webView.isInspectable = true }
        #endif

        if let url = URL(string: "\(LocalSchemeHandler.scheme)://\(LocalSchemeHandler.host)/index.html") {
            webView.load(URLRequest(url: url))
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKUIDelegate, WKNavigationDelegate {

        // Called by WebKit when the page asks for the microphone (iOS 15+).
        // The system-level microphone permission (NSMicrophoneUsageDescription)
        // is still requested by iOS on first use; once the user allows it there,
        // we grant capture to our own bundled origin without a second prompt.
        @available(iOS 15.0, *)
        func webView(_ webView: WKWebView,
                     requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                     initiatedByFrame frame: WKFrameInfo,
                     type: WKMediaCaptureType,
                     decisionHandler: @escaping (WKPermissionDecision) -> Void) {
            let isOwnOrigin = origin.protocol == LocalSchemeHandler.scheme
                && origin.host == LocalSchemeHandler.host
            let wantsMicrophoneOnly = (type == .microphone)
            decisionHandler(isOwnOrigin && wantsMicrophoneOnly ? .grant : .deny)
        }

        // Keep navigation inside the bundled app; open any external http(s)
        // link in Safari instead.
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow); return
            }
            if url.scheme == LocalSchemeHandler.scheme || url.scheme == "about" || url.scheme == "blob" {
                decisionHandler(.allow)
            } else {
                if url.scheme == "http" || url.scheme == "https" || url.scheme == "mailto" {
                    UIApplication.shared.open(url)
                }
                decisionHandler(.cancel)
            }
        }

        // If the web content process is killed (e.g. memory pressure), reload.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            webView.reload()
        }
    }
}
