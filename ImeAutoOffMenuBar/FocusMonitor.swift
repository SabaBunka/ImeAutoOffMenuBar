// NSWorkspace.didActivateApplicationNotificationを監視する。
// アプリ切り替え時オフが有効な場合、アクティブアプリ切り替え時にIME切り替え要求を実行する。
import AppKit

final class FocusMonitor {
    private let settings: AppSettings
    private let imeController: IMEController
    private var observer: NSObjectProtocol?

    init(settings: AppSettings, imeController: IMEController) {
        self.settings = settings
        self.imeController = imeController
    }

    func start() {
        guard observer == nil else { return }

        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: nil
        ) { [weak self] notification in
            self?.handleAppActivated(notification: notification)
        }
    }

    func stop() {
        guard let observer else { return }
        NSWorkspace.shared.notificationCenter.removeObserver(observer)
        self.observer = nil
    }

    deinit {
        stop()
    }

    private func handleAppActivated(notification: Notification) {
        guard settings.isAppSwitchOffEnabled else { return }

        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if settings.isExcluded(bundleIdentifier: app?.bundleIdentifier) {
            return
        }

        imeController.requestSwitchToABC(reason: app?.bundleIdentifier ?? "unknown")
    }
}
