// 最終入力後オフの秒数入力とログイン時起動チェックボックスを表示する。
// 変更を即時反映する。
import AppKit

final class SettingsWindowController: NSWindowController, NSTextFieldDelegate {
    private let settings: AppSettings
    private let loginItemManager: LoginItemManager
    private let delayField = NSTextField()
    private let launchAtLoginCheckbox = NSButton(checkboxWithTitle: "ログイン時に起動", target: nil, action: nil)
    private var settingsObserver: NSObjectProtocol?

    init(settings: AppSettings, loginItemManager: LoginItemManager) {
        self.settings = settings
        self.loginItemManager = loginItemManager

        let contentView = NSView(frame: NSRect(x: 0, y: 0, width: 360, height: 140))
        let window = NSWindow(
            contentRect: contentView.frame,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "設定"
        window.contentView = contentView
        window.isReleasedWhenClosed = false

        super.init(window: window)

        setupContent(in: contentView)
        refreshControls()
        observeSettings()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        if let settingsObserver {
            NotificationCenter.default.removeObserver(settingsObserver)
        }
    }

    override func showWindow(_ sender: Any?) {
        refreshControls()
        super.showWindow(sender)
        window?.center()
        window?.makeKeyAndOrderFront(sender)
        NSApp.activate(ignoringOtherApps: true)
    }

    func controlTextDidChange(_ obj: Notification) {
        applyDelayField()
    }

    private func setupContent(in contentView: NSView) {
        let titleLabel = NSTextField(labelWithString: "最終入力後オフ")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        delayField.translatesAutoresizingMaskIntoConstraints = false
        delayField.alignment = .right
        delayField.delegate = self
        delayField.formatter = integerFormatter()
        delayField.target = self
        delayField.action = #selector(delayFieldAction)

        let secondsLabel = NSTextField(labelWithString: "秒")
        secondsLabel.translatesAutoresizingMaskIntoConstraints = false

        launchAtLoginCheckbox.translatesAutoresizingMaskIntoConstraints = false
        launchAtLoginCheckbox.target = self
        launchAtLoginCheckbox.action = #selector(toggleLaunchAtLogin)

        contentView.addSubview(titleLabel)
        contentView.addSubview(delayField)
        contentView.addSubview(secondsLabel)
        contentView.addSubview(launchAtLoginCheckbox)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 28),

            delayField.leadingAnchor.constraint(equalTo: titleLabel.trailingAnchor, constant: 16),
            delayField.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            delayField.widthAnchor.constraint(equalToConstant: 80),

            secondsLabel.leadingAnchor.constraint(equalTo: delayField.trailingAnchor, constant: 8),
            secondsLabel.centerYAnchor.constraint(equalTo: delayField.centerYAnchor),

            launchAtLoginCheckbox.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            launchAtLoginCheckbox.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 28)
        ])
    }

    private func observeSettings() {
        settingsObserver = NotificationCenter.default.addObserver(
            forName: AppSettings.didChangeNotification,
            object: settings,
            queue: .main
        ) { [weak self] _ in
            self?.refreshControls()
        }
    }

    private func refreshControls() {
        if delayField.stringValue != String(settings.idleOffDelaySeconds) {
            delayField.stringValue = String(settings.idleOffDelaySeconds)
        }

        let actualLoginEnabled = loginItemManager.isEnabled
        if settings.isLaunchAtLoginEnabled != actualLoginEnabled {
            settings.isLaunchAtLoginEnabled = actualLoginEnabled
        }
        launchAtLoginCheckbox.state = actualLoginEnabled ? .on : .off
    }

    @objc private func delayFieldAction() {
        applyDelayField()
    }

    private func applyDelayField() {
        guard let value = Int(delayField.stringValue), value > 0 else { return }
        if settings.idleOffDelaySeconds != value {
            settings.idleOffDelaySeconds = value
        }
    }

    @objc private func toggleLaunchAtLogin() {
        let desired = launchAtLoginCheckbox.state == .on
        do {
            try loginItemManager.setEnabled(desired)
            settings.isLaunchAtLoginEnabled = desired
        } catch {
            refreshControls()
        }
    }

    private func integerFormatter() -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.allowsFloats = false
        formatter.minimum = 1
        formatter.maximum = 86_400
        return formatter
    }
}
