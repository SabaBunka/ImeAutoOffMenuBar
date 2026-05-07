// キー入力を監視する。
// 有効時に最終入力から設定秒数が経過するとIME切り替え要求を実行する。
import AppKit

final class IdleInputMonitor {
    private struct Configuration {
        var isEnabled: Bool
        var delay: TimeInterval
    }

    private let settings: AppSettings
    private let imeController: IMEController

    private let stateLock = NSLock()
    private let timerQueue = DispatchQueue(label: "ImeAutoOffMenuBar.IdleInputMonitor.timer")

    private var idleTimer: DispatchSourceTimer?
    private var settingsObserver: NSObjectProtocol?
    private var configuration = Configuration(isEnabled: false, delay: 10)
    private var lastObservedKeyIdleDuration: TimeInterval = 0
    private var hasFiredForCurrentIdlePeriod = false

    init(settings: AppSettings, imeController: IMEController) {
        self.settings = settings
        self.imeController = imeController
    }

    func start() {
        guard settingsObserver == nil else { return }

        // 設定変更監視を開始し、現在の設定に合わせて入力監視を起動または停止する。
        settingsObserver = NotificationCenter.default.addObserver(
            forName: AppSettings.didChangeNotification,
            object: settings,
            queue: .main
        ) { [weak self] _ in
            self?.applyCurrentSettings()
        }

        applyCurrentSettings()
    }

    func stop() {
        // 待機中のタイマーと通知監視を解除する。
        stopIdleTimer()

        if let settingsObserver {
            NotificationCenter.default.removeObserver(settingsObserver)
            self.settingsObserver = nil
        }
    }

    deinit {
        stop()
    }

    private func applyCurrentSettings() {
        let nextConfiguration = Configuration(
            isEnabled: settings.isIdleOffEnabled,
            delay: TimeInterval(max(1, settings.idleOffDelaySeconds))
        )

        stateLock.lock()
        configuration = nextConfiguration
        lastObservedKeyIdleDuration = Self.currentKeyIdleDuration()
        hasFiredForCurrentIdlePeriod = false
        stateLock.unlock()

        if nextConfiguration.isEnabled {
            startIdleTimer()
        } else {
            stopIdleTimer()
        }
    }

    private func startIdleTimer() {
        guard idleTimer == nil else { return }

        let timer = DispatchSource.makeTimerSource(queue: timerQueue)
        timer.schedule(deadline: .now() + .milliseconds(250), repeating: .milliseconds(250), leeway: .milliseconds(100))
        timer.setEventHandler { [weak self] in
            self?.checkIdleDeadline()
        }

        idleTimer = timer
        timer.resume()
    }

    private func stopIdleTimer() {
        idleTimer?.setEventHandler {}
        idleTimer?.cancel()
        idleTimer = nil
    }

    private func checkIdleDeadline() {
        let keyIdleDuration = Self.currentKeyIdleDuration()
        let shouldSwitch: Bool

        stateLock.lock()
        if keyIdleDuration < lastObservedKeyIdleDuration {
            hasFiredForCurrentIdlePeriod = false
        }
        lastObservedKeyIdleDuration = keyIdleDuration

        shouldSwitch = configuration.isEnabled && !hasFiredForCurrentIdlePeriod && keyIdleDuration >= configuration.delay
        if shouldSwitch {
            hasFiredForCurrentIdlePeriod = true
        }
        stateLock.unlock()

        if shouldSwitch {
            imeController.requestSwitchToABC(reason: "最終入力後オフ")
        }
    }

    private static func currentKeyIdleDuration() -> TimeInterval {
        CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: .keyDown)
    }
}
