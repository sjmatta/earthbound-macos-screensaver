import AppKit
import WebKit
import os.log

private let log = OSLog(subsystem: "com.sjmatta.earthbound-screensaver", category: "Renderer")

final class WeakSettingsHandler: NSObject, WKScriptMessageHandler {
    weak var owner: BattleBackgroundView?
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let value = message.body as? [String: Any] else { return }
        SettingsStore.save(value)
        owner?.applySettings()
    }
}

// Shared by the legacy saver, preview app, and experimental extension.
final class BattleBackgroundView: NSView, WKNavigationDelegate {
    private(set) var webView: WKWebView!
    private let settingsHandler = WeakSettingsHandler()
    private var active = false
    private var loaded = false
    private var recoveryAttempts = 0
    private let controls: Bool
    private let errorLabel = NSTextField(wrappingLabelWithString: "")

    init(frame: NSRect, controls: Bool = false) {
        self.controls = controls
        super.init(frame: frame)
        let config = WKWebViewConfiguration()
        settingsHandler.owner = self
        config.userContentController.add(settingsHandler, name: "settingsChanged")
        webView = WKWebView(frame: bounds, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        addSubview(webView)
        errorLabel.textColor = .white
        errorLabel.isHidden = true
        errorLabel.frame = NSRect(x: 24, y: 24, width: 500, height: 70)
        errorLabel.autoresizingMask = [.width]
        addSubview(errorLabel)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(settingsChanged), name: SettingsStore.didChange, object: nil)
    }
    required init?(coder: NSCoder) { fatalError("Use init(frame:controls:)") }
    deinit { DistributedNotificationCenter.default().removeObserver(self) }

    func start() {
        guard !active else { return }
        active = true; recoveryAttempts = 0
        loadContent()
    }
    func stop() {
        active = false; loaded = false
        webView.stopLoading()
        webView.loadHTMLString("", baseURL: nil)
    }
    private func loadContent() {
        let bundle = Bundle(for: BattleBackgroundView.self)
        guard let html = bundle.url(forResource: "index", withExtension: "html", subdirectory: "Resources") else {
            showError("The bundled backgrounds could not be found. Rebuild or reinstall EarthBound.")
            return
        }
        var url = URLComponents(url: html, resolvingAgainstBaseURL: false)!
        url.queryItems = [URLQueryItem(name: "settings", value: SettingsStore.json), URLQueryItem(name: "preview", value: String(controls))]
        loaded = false
        webView.loadFileURL(url.url!, allowingReadAccessTo: html.deletingLastPathComponent())
    }
    @objc private func settingsChanged() { applySettings() }
    func applySettings() {
        guard active && loaded else { return }
        webView.evaluateJavaScript("window.setScreensaverSettings(\(SettingsStore.json))") { _, error in
            if let error = error { os_log("Settings failed: %{public}@", log: log, type: .error, error.localizedDescription) }
        }
    }
    private func showError(_ message: String) {
        errorLabel.stringValue = message; errorLabel.isHidden = false
        os_log("%{public}@", log: log, type: .error, message)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded = active && webView.url?.isFileURL == true
        guard loaded else { return }
        errorLabel.isHidden = true
        applySettings()
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if active { showError(error.localizedDescription) }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if active && (error as NSError).code != NSURLErrorCancelled { showError(error.localizedDescription) }
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        guard active else { return }
        if recoveryAttempts < 1 { recoveryAttempts += 1; loadContent() }
        else { showError("The renderer stopped. Close and reopen the preview or screensaver to retry.") }
    }
}
