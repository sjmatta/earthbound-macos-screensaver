import ScreenSaver
import WebKit

class EarthboundScreensaverView: ScreenSaverView {
    private var renderer: BattleBackgroundView!
    private static let hostExit = DelayedHostExit(
        schedule: { DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: $0) },
        action: { if ProcessInfo.processInfo.processName == "legacyScreenSaver" { exit(0) } }
    )
    private let sheet = ConfigureSheetController()
    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        renderer = BattleBackgroundView(frame: bounds)
        disableWebViewOcclusionDetection()
        renderer.autoresizingMask = [.width, .height]
        addSubview(renderer)
        sheet.onSettingsChanged = { [weak self] in self?.renderer.applySettings() }
        if !isPreview {
            DistributedNotificationCenter.default().addObserver(self, selector: #selector(willStop), name: Notification.Name("com.apple.screensaver.willstop"), object: nil)
        }
    }
    private func disableWebViewOcclusionDetection() {
        let webView = renderer.webView!
        // The selector takes a scalar BOOL; perform(_:with:) passes an object.
        let selector = NSSelectorFromString("_setWindowOcclusionDetectionEnabled:")
        if webView.responds(to: selector) {
            typealias SetOcclusion = @convention(c) (AnyObject, Selector, Bool) -> Void
            let call = unsafeBitCast(webView.method(for: selector), to: SetOcclusion.self)
            call(webView, selector, false)
        }
    }
    required init?(coder: NSCoder) { return nil }
    deinit { DistributedNotificationCenter.default().removeObserver(self) }
    @objc private func willStop() {
        renderer.stop()
        Self.hostExit.request()
    }
    override func startAnimation() {
        super.startAnimation()
        Self.hostExit.cancel()
        renderer.start()
    }
    override func stopAnimation() { renderer.stop(); super.stopAnimation() }
    override func hitTest(_ point: NSPoint) -> NSView? { self }
    override var hasConfigureSheet: Bool { true }
    override var configureSheet: NSWindow? { sheet.createConfigureSheet() }
}
