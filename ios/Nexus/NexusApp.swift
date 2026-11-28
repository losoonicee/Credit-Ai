import SwiftUI
import WebKit
import UIKit

@main struct NexusApp: App {
    var body: some Scene { WindowGroup { CommandCenter().preferredColorScheme(.dark) } }
}

struct CommandCenter: View {
    @AppStorage("serverOrigin") private var serverOrigin = ""
    @State private var showSettings = false
    @State private var draft = ""
    @State private var error = ""
    @State private var generation = UUID()
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "cpu").foregroundStyle(.cyan)
                Text(serverOrigin.isEmpty ? "DEVICE MODE" : "PRIVATE SERVER").font(.caption.bold()).foregroundStyle(.secondary)
                Spacer()
                Button { generation = UUID() } label: { Image(systemName: "arrow.clockwise") }.accessibilityLabel("Reload dashboard")
                Button { draft = serverOrigin; error = ""; showSettings = true } label: { Label("Server", systemImage: "slider.horizontal.3") }.font(.subheadline.bold())
            }.padding(.horizontal, 16).padding(.vertical, 10).tint(.cyan)
            Dashboard(origin: URL(string: serverOrigin), offline: serverOrigin.isEmpty).id(generation)
        }.background(Color(red: 0.04, green: 0.07, blue: 0.12))
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                Form {
                    Section("Private NEXUS server") {
                        TextField("https://your-server.example", text: $draft).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                        Text("Use the HTTPS address of your own deployed NEXUS backend. Enter its access token in the dashboard when prompted. The AI model key stays on the server.").font(.footnote)
                        if !error.isEmpty { Text(error).foregroundStyle(.red) }
                        Button("Connect") {
                            guard let c = URLComponents(string: draft.trimmingCharacters(in: .whitespacesAndNewlines)), c.scheme?.lowercased() == "https", let host = c.host, !host.isEmpty, c.user == nil, c.password == nil, c.query == nil, c.fragment == nil, c.path.isEmpty || c.path == "/", let url = c.url else { error = "Enter an HTTPS server origin without a path or credentials."; return }
                            serverOrigin = url.absoluteString; generation = UUID(); showSettings = false
                        }
                    }
                    Section("Offline") {
                        Button("Use on-device mode") { serverOrigin = ""; generation = UUID(); showSettings = false }
                        Text("Local missions and memory are separate from server missions. No synchronization is implemented. Offline mode prepares rule-based plans only.").font(.footnote)
                    }
                    Section("Privacy") { Text("Prototype: do not store client identifiers, financial account numbers, passwords or sensitive records. No always-on execution occurs on iOS.").font(.footnote) }
                }.navigationTitle("Connection").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showSettings = false } } }
            }
        }
    }
}

struct Dashboard: UIViewRepresentable {
    let origin: URL?
    let offline: Bool
    func makeCoordinator() -> Coordinator { Coordinator(origin: origin, offline: offline) }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        // The bridge is never registered in server mode.
        config.websiteDataStore = offline ? .default() : .nonPersistent()
        if offline {
            let controller = config.userContentController
            let bytes = (try? Data(contentsOf: Coordinator.stateURL)) ?? Data("null".utf8)
            let encoded = bytes.base64EncodedString()
            let js = "try { window.nexusInitialState = JSON.parse(new TextDecoder().decode(Uint8Array.from(atob('\(encoded)'), c=>c.charCodeAt(0)))) } catch(e) { window.nexusInitialState = null }"
            controller.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            controller.add(context.coordinator, name: "nexusSave")
            controller.add(context.coordinator, name: "nexusExport")
        }
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator; view.uiDelegate = context.coordinator
        view.isOpaque = false; view.backgroundColor = UIColor(red: 0.04, green: 0.07, blue: 0.12, alpha: 1)
        view.scrollView.contentInsetAdjustmentBehavior = .never
        if offline, let html = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") { view.loadFileURL(html, allowingReadAccessTo: html.deletingLastPathComponent()) }
        else if !offline, let origin { view.load(URLRequest(url: origin)) }
        else { view.loadHTMLString("<h2>Dashboard unavailable. Open Server to change modes.</h2>", baseURL: nil) }
        return view
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.stopLoading()
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "nexusSave")
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "nexusExport")
        uiView.navigationDelegate = nil; uiView.uiDelegate = nil
    }
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let origin: URL?; let offline: Bool
        init(origin: URL?, offline: Bool) { self.origin = origin; self.offline = offline }
        static var stateURL: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("nexus-state.json") }
        func presenter() -> UIViewController? {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            var root = scenes.first(where: { $0.activationState == .foregroundActive })?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            while let next = root?.presentedViewController { root = next }
            return root
        }
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard offline, message.frameInfo.isMainFrame, let str = message.body as? String, let data = str.data(using: .utf8), data.count <= 10_000_000, (try? JSONSerialization.jsonObject(with: data)) is [String: Any] else { return }
            do {
                if message.name == "nexusSave" {
                    let url = Self.stateURL
                    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
                    var mutable = url; var values = URLResourceValues(); values.isExcludedFromBackup = true; try mutable.setResourceValues(values)
                } else if message.name == "nexusExport" {
                    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    let file = folder.appendingPathComponent("nexus-backup.json")
                    try data.write(to: file, options: [.atomic, .completeFileProtection])
                    let vc = UIActivityViewController(activityItems: [file], applicationActivities: nil)
                    vc.completionWithItemsHandler = { _,_,_,_ in try? FileManager.default.removeItem(at: folder) }
                    presenter()?.present(vc, animated: true)
                }
            } catch { let alert = UIAlertController(title: "Storage error", message: "NEXUS could not save or export this data.", preferredStyle: .alert); alert.addAction(UIAlertAction(title: "OK", style: .default)); presenter()?.present(alert, animated: true) }
        }
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else { decisionHandler(.cancel); return }
            if offline { decisionHandler(url.isFileURL ? .allow : .cancel); return }
            let allowed = url.scheme?.lowercased() == "https" && url.host?.lowercased() == origin?.host?.lowercased() && (url.port ?? 443) == (origin?.port ?? 443)
            decisionHandler(allowed ? .allow : .cancel)
        }
        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
            guard let vc = presenter() else { completionHandler(nil); return }
            let alert = UIAlertController(title: "NEXUS server", message: prompt, preferredStyle: .alert)
            alert.addTextField { $0.text = defaultText; $0.isSecureTextEntry = true; $0.autocapitalizationType = .none; $0.autocorrectionType = .no }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "Continue", style: .default) { _ in completionHandler(alert.textFields?.first?.text) })
            vc.present(alert, animated: true)
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            let alert = UIAlertController(title: "Connection failed", message: "Check your HTTPS server address or switch to device mode.", preferredStyle: .alert); alert.addAction(UIAlertAction(title: "OK", style: .default)); presenter()?.present(alert, animated: true)
        }
    }
}
