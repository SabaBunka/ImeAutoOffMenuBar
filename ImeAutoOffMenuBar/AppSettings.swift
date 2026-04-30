import Foundation

final class AppSettings {
    private enum Keys {
        static let isEnabled = "isEnabled"
        static let isLaunchAtLoginEnabled = "isLaunchAtLoginEnabled"
        static let excludedBundleIdentifiers = "excludedBundleIdentifiers"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        registerDefaults()
    }

    var isEnabled: Bool {
        get { defaults.bool(forKey: Keys.isEnabled) }
        set { defaults.set(newValue, forKey: Keys.isEnabled) }
    }

    var isLaunchAtLoginEnabled: Bool {
        get { defaults.bool(forKey: Keys.isLaunchAtLoginEnabled) }
        set { defaults.set(newValue, forKey: Keys.isLaunchAtLoginEnabled) }
    }

    var excludedBundleIdentifiers: Set<String> {
        get {
            let array = defaults.array(forKey: Keys.excludedBundleIdentifiers) as? [String] ?? []
            return Set(array)
        }
        set {
            defaults.set(Array(newValue).sorted(), forKey: Keys.excludedBundleIdentifiers)
        }
    }

    func isExcluded(bundleIdentifier: String?) -> Bool {
        guard let bundleIdentifier else { return false }
        return excludedBundleIdentifiers.contains(bundleIdentifier)
    }

    private func registerDefaults() {
        defaults.register(defaults: [
            Keys.isEnabled: true,
            Keys.isLaunchAtLoginEnabled: false,
            Keys.excludedBundleIdentifiers: []
        ])
    }
}
