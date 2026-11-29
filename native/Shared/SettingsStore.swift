import AppKit
import ScreenSaver

enum SettingsStore {
    private static let domain = "com.sjmatta.earthbound-screensaver"
    static let didChange = Notification.Name("\(domain).settingsChanged")
    static var defaults: ScreenSaverDefaults { ScreenSaverDefaults(forModuleWithName: domain)! }
    static var values: [String: Any] {
        var result = defaults.dictionary(forKey: "rendererSettings") ?? [:]
        if result["interval"] == nil { result["interval"] = defaults.object(forKey: "interval") ?? 60 }
        if result["showLayerNames"] == nil { result["showLayerNames"] = defaults.object(forKey: "showLayerNames") ?? true }
        return result
    }
    static var json: String {
        guard let data = try? JSONSerialization.data(withJSONObject: values, options: [.sortedKeys]), let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }
    static func save(_ input: [String: Any]) {
        let keys = Set(["mode", "scale", "interval", "showLayerNames", "favoritesOnly", "favorites", "excluded"])
        var clean = input.filter { keys.contains($0.key) }
        clean["interval"] = min(300, max(5, (input["interval"] as? NSNumber)?.intValue ?? 60))
        defaults.set(clean, forKey: "rendererSettings")
        defaults.synchronize()
        DistributedNotificationCenter.default().postNotificationName(didChange, object: nil, userInfo: nil, deliverImmediately: true)
    }
}
