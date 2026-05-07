import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = AppSettings()
    private let imeController = IMEController()
    private var focusMonitor: FocusMonitor?
    private var idleInputMonitor: IdleInputMonitor?
    private var menuBarController: MenuBarController?
    private let loginItemManager = LoginItemManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        focusMonitor = FocusMonitor(settings: settings, imeController: imeController)
        focusMonitor?.start()

        idleInputMonitor = IdleInputMonitor(settings: settings, imeController: imeController)
        idleInputMonitor?.start()

        menuBarController = MenuBarController(
            settings: settings,
            loginItemManager: loginItemManager
        )

        if settings.isEnabled {
            imeController.requestSwitchToABC(reason: "起動時")
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        focusMonitor?.stop()
        idleInputMonitor?.stop()
    }
}
