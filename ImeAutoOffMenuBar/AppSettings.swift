// UserDefaultsで設定を管理する。
// アプリ切り替え時オフ、最終入力後オフ、ログイン起動、除外バンドルIDを保持する。
import Foundation

final class AppSettings {
    static let didChangeNotification = Notification.Name("AppSettingsDidChangeNotification")

    private enum Keys {
        static let isAppSwitchOffEnabled = "isAppSwitchOffEnabled"
        static let isIdleOffEnabled = "isIdleOffEnabled"
        static let idleOffDelaySeconds = "idleOffDelaySeconds"
        static let isLaunchAtLoginEnabled = "isLaunchAtLoginEnabled"
        static let excludedBundleIdentifiers = "excludedBundleIdentifiers"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        registerDefaults()
    }

    var isAppSwitchOffEnabled: Bool {
        get { defaults.bool(forKey: Keys.isAppSwitchOffEnabled) }
        set {
            guard newValue != isAppSwitchOffEnabled else { return }
            defaults.set(newValue, forKey: Keys.isAppSwitchOffEnabled)
            notifyChange()
        }
    }

    var isIdleOffEnabled: Bool {
        get { defaults.bool(forKey: Keys.isIdleOffEnabled) }
        set {
            guard newValue != isIdleOffEnabled else { return }
            defaults.set(newValue, forKey: Keys.isIdleOffEnabled)
            notifyChange()
        }
    }

    var idleOffDelaySeconds: Int {
        get { defaults.integer(forKey: Keys.idleOffDelaySeconds) }
        set {
            let normalizedValue = max(1, newValue)
            guard normalizedValue != idleOffDelaySeconds else { return }
            defaults.set(normalizedValue, forKey: Keys.idleOffDelaySeconds)
            notifyChange()
        }
    }

    var isLaunchAtLoginEnabled: Bool {
        get { defaults.bool(forKey: Keys.isLaunchAtLoginEnabled) }
        set {
            guard newValue != isLaunchAtLoginEnabled else { return }
            defaults.set(newValue, forKey: Keys.isLaunchAtLoginEnabled)
            notifyChange()
        }
    }

    var excludedBundleIdentifiers: Set<String> {
        get {
            let array = defaults.array(forKey: Keys.excludedBundleIdentifiers) as? [String] ?? []
            return Set(array)
        }
        set {
            guard newValue != excludedBundleIdentifiers else { return }
            defaults.set(Array(newValue).sorted(), forKey: Keys.excludedBundleIdentifiers)
            notifyChange()
        }
    }

    func isExcluded(bundleIdentifier: String?) -> Bool {
        guard let bundleIdentifier else { return false }
        return excludedBundleIdentifiers.contains(bundleIdentifier)
    }

    private func registerDefaults() {
        defaults.register(defaults: [
            Keys.isAppSwitchOffEnabled: true,
            Keys.isIdleOffEnabled: false,
            Keys.idleOffDelaySeconds: 10,
            Keys.isLaunchAtLoginEnabled: false,
            Keys.excludedBundleIdentifiers: []
        ])
    }

    private func notifyChange() {
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }
}
