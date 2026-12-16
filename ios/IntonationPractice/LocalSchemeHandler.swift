import Foundation
import WebKit

/// Serves files bundled in the app (the "Web" folder reference) under the
/// custom scheme app://intonation/<path>. Everything is local, so the app
/// works offline.
final class LocalSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "app"
    static let host = "intonation"

    private let rootDirectory: URL?
    /// Tasks that WebKit has stopped; they must not receive further callbacks.
    /// Tasks are retained here while in flight so their identity stays unique.
    private var inFlight = [ObjectIdentifier: WKURLSchemeTask]()
    private var stoppedTasks = Set<ObjectIdentifier>()

    init(rootDirectory: URL?) {
        self.rootDirectory = rootDirectory?.standardizedFileURL
        super.init()
    }

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        let id = ObjectIdentifier(task)
        inFlight[id] = task
        defer { inFlight[id] = nil; stoppedTasks.remove(id) }

        guard let url = task.request.url else { return }
        guard let root = rootDirectory else {
            respond(task, status: 500, body: Data("Bundled Web folder not found".utf8), contentType: "text/plain; charset=utf-8")
            return
        }

        var path = url.path
        if path.isEmpty || path == "/" { path = "/index.html" }
        let relative = String(path.dropFirst()) // drop leading "/"
        let fileURL = root.appendingPathComponent(relative).standardizedFileURL

        // Prevent path traversal outside the Web folder.
        guard fileURL.path == root.path || fileURL.path.hasPrefix(root.path + "/") else {
            respond(task, status: 403, body: Data("Forbidden".utf8), contentType: "text/plain; charset=utf-8")
            return
        }

        guard let data = try? Data(contentsOf: fileURL) else {
            respond(task, status: 404, body: Data("Not found: \(relative)".utf8), contentType: "text/plain; charset=utf-8")
            return
        }

        respond(task, status: 200, body: data,
                contentType: Self.mimeType(for: fileURL.pathExtension.lowercased()))
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {
        stoppedTasks.insert(ObjectIdentifier(task))
    }

    private func respond(_ task: WKURLSchemeTask, status: Int, body: Data, contentType: String) {
        guard let url = task.request.url else { return }
        let headers = [
            "Content-Type": contentType,
            "Content-Length": String(body.count),
            "Cache-Control": "no-cache"
        ]
        guard let response = HTTPURLResponse(url: url, statusCode: status,
                                             httpVersion: "HTTP/1.1",
                                             headerFields: headers) else { return }
        guard !stoppedTasks.contains(ObjectIdentifier(task)) else { return }
        task.didReceive(response)
        guard !stoppedTasks.contains(ObjectIdentifier(task)) else { return }
        task.didReceive(body)
        guard !stoppedTasks.contains(ObjectIdentifier(task)) else { return }
        task.didFinish()
    }

    static func mimeType(for ext: String) -> String {
        switch ext {
        case "html", "htm": return "text/html; charset=utf-8"
        case "js", "mjs": return "text/javascript; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "json": return "application/json; charset=utf-8"
        case "webmanifest": return "application/manifest+json; charset=utf-8"
        case "svg": return "image/svg+xml"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "mp3": return "audio/mpeg"
        case "m4a", "mp4": return "audio/mp4"
        case "wav": return "audio/wav"
        case "ogg": return "audio/ogg"
        case "wasm": return "application/wasm"
        case "txt": return "text/plain; charset=utf-8"
        default: return "application/octet-stream"
        }
    }
}
