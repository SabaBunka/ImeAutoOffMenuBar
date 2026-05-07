// メニューバーアイコンとメニューを構築する。
// 「アプリ切り替え時オフ: ON/OFF」「最終入力後オフ: N秒」「設定...」「Quit」を表示する。
import AppKit

final class MenuBarController: NSObject {
    private let settings: AppSettings
    private let loginItemManager: LoginItemManager
    private lazy var settingsWindowController = SettingsWindowController(
        settings: settings,
        loginItemManager: loginItemManager
    )
    private var settingsObserver: NSObjectProtocol?

    private let statusItem: NSStatusItem
    private let menu = NSMenu()

    private let appSwitchOffItem = NSMenuItem(title: "アプリ切り替え時オフ: ON", action: #selector(toggleAppSwitchOff), keyEquivalent: "")
    private let idleOffItem = NSMenuItem(title: "最終入力後オフ: 10秒", action: #selector(toggleIdleOff), keyEquivalent: "")
    private let settingsItem = NSMenuItem(title: "設定...", action: #selector(openSettings), keyEquivalent: ",")
    private let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")

    init(settings: AppSettings, loginItemManager: LoginItemManager) {
        self.settings = settings
        self.loginItemManager = loginItemManager
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        setupStatusItem()
        setupMenu()
        observeSettings()
        refreshMenuState()
    }

    deinit {
        if let settingsObserver {
            NotificationCenter.default.removeObserver(settingsObserver)
        }
    }

    private func setupStatusItem() {
        if let button = statusItem.button {
            if let customIcon = NSImage(named: "MenuBarIcon") {
                customIcon.isTemplate = true
                button.image = customIcon
            } else {
                button.image = NSImage(systemSymbolName: "character.cursor.ibeam", accessibilityDescription: "IME Auto Off")
            }
            button.imagePosition = .imageOnly
            button.toolTip = "フォーカス切替時にIMEを英数へ"
        }
        statusItem.menu = menu
    }

    private func setupMenu() {
        appSwitchOffItem.target = self
        idleOffItem.target = self
        settingsItem.target = self
        quitItem.target = self

        menu.addItem(appSwitchOffItem)
        menu.addItem(idleOffItem)
        menu.addItem(.separator())
        menu.addItem(settingsItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)
    }

    private func observeSettings() {
        settingsObserver = NotificationCenter.default.addObserver(
            forName: AppSettings.didChangeNotification,
            object: settings,
            queue: .main
        ) { [weak self] _ in
            self?.refreshMenuState()
        }
    }

    private func refreshMenuState() {
        appSwitchOffItem.title = settings.isAppSwitchOffEnabled ? "アプリ切り替え時オフ: ON" : "アプリ切り替え時オフ: OFF"
        appSwitchOffItem.state = settings.isAppSwitchOffEnabled ? .on : .off

        let actualLoginEnabled = loginItemManager.isEnabled
        settings.isLaunchAtLoginEnabled = actualLoginEnabled

        idleOffItem.title = "最終入力後オフ: \(settings.idleOffDelaySeconds)秒"
        idleOffItem.state = settings.isIdleOffEnabled ? .on : .off
    }

    @objc private func toggleAppSwitchOff() {
        settings.isAppSwitchOffEnabled.toggle()
        refreshMenuState()
    }

    @objc private func toggleIdleOff() {
        settings.isIdleOffEnabled.toggle()
        refreshMenuState()
    }

    @objc private func openSettings() {
        settingsWindowController.showWindow(nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
