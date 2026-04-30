import AppKit

final class MenuBarController: NSObject {
    private let settings: AppSettings
    private let loginItemManager: LoginItemManager

    private let statusItem: NSStatusItem
    private let menu = NSMenu()

    private let toggleItem = NSMenuItem(title: "機能: ON", action: #selector(toggleEnabled), keyEquivalent: "")
    private let loginItemToggle = NSMenuItem(title: "ログイン時に起動: OFF", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
    private let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")

    init(settings: AppSettings, loginItemManager: LoginItemManager) {
        self.settings = settings
        self.loginItemManager = loginItemManager
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        setupStatusItem()
        setupMenu()
        refreshMenuState()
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
        toggleItem.target = self
        loginItemToggle.target = self
        quitItem.target = self

        menu.addItem(toggleItem)
        menu.addItem(loginItemToggle)
        menu.addItem(.separator())
        menu.addItem(quitItem)
    }

    private func refreshMenuState() {
        toggleItem.title = settings.isEnabled ? "機能: ON" : "機能: OFF"
        toggleItem.state = settings.isEnabled ? .on : .off

        let actualLoginEnabled = loginItemManager.isEnabled
        settings.isLaunchAtLoginEnabled = actualLoginEnabled
        loginItemToggle.title = actualLoginEnabled ? "ログイン時に起動: ON" : "ログイン時に起動: OFF"
        loginItemToggle.state = actualLoginEnabled ? .on : .off
    }

    @objc private func toggleEnabled() {
        settings.isEnabled.toggle()
        refreshMenuState()
    }

    @objc private func toggleLaunchAtLogin() {
        let desired = !loginItemManager.isEnabled
        do {
            try loginItemManager.setEnabled(desired)
            settings.isLaunchAtLoginEnabled = desired
        } catch {
            // 失敗時は状態再取得のみ行う
        }
        refreshMenuState()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
