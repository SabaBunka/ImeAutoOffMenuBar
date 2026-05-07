// キー入力を監視する。
// 有効時に最終入力から設定秒数が経過するとIME切り替え要求を実行する。
import AppKit

final class IdleInputMonitor {
    private let settings: AppSettings
    private let imeController: IMEController
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var pendingWorkItem: DispatchWorkItem?
    private var settingsObserver: NSObjectProtocol?

    init(settings: AppSettings, imeController: IMEController) {
        self.settings = settings
        self.imeController = imeController
    }

    func start() {
        // 入力監視と設定変更監視を開始し、現在の設定で待機タイマーを組み直す。
        startEventTap()
        settingsObserver = NotificationCenter.default.addObserver(
            forName: AppSettings.didChangeNotification,
            object: settings,
            queue: .main
        ) { [weak self] _ in
            self?.scheduleSwitchAfterIdle()
        }
    }

    func stop() {
        // 待機中のタイマー、通知監視、イベントタップをすべて解除する。
        pendingWorkItem?.cancel()
        pendingWorkItem = nil

        if let settingsObserver {
            NotificationCenter.default.removeObserver(settingsObserver)
            self.settingsObserver = nil
        }

        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
            self.runLoopSource = nil
        }

        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            self.eventTap = nil
        }
    }

    deinit {
        stop()
    }

    private func startEventTap() {
        guard eventTap == nil else { return }

        // アクセシビリティ権限が未許可の場合は、ここで許可ダイアログを要求する。
        if !CGPreflightListenEventAccess() {
            _ = CGRequestListenEventAccess()
        }

        // IMEオフの起点にしたいキー入力だけを監視対象にする。
        let mask = [
            CGEventType.keyDown
        ].reduce(CGEventMask(0)) { result, type in
            result | (1 << CGEventMask(type.rawValue))
        }

        // Cのコールバックからこのインスタンスへ戻れるように、selfをrefconへ詰める。
        let refcon = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .tailAppendEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, _, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let monitor = Unmanaged<IdleInputMonitor>.fromOpaque(refcon).takeUnretainedValue()
                monitor.handleInputEvent()
                return Unmanaged.passUnretained(event)
            },
            userInfo: refcon
        ) else {
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)

        if let runLoopSource {
            // メインRunLoopへ登録してイベントタップを有効化する。
            CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    private func handleInputEvent() {
        // CGEventTapのコールバックはメインスレッドとは限らないため、タイマー更新はメインへ戻す。
        DispatchQueue.main.async { [weak self] in
            self?.scheduleSwitchAfterIdle()
        }
    }

    private func scheduleSwitchAfterIdle() {
        // 新しい入力や設定変更が来たら、前回予約したIME切り替えは無効化する。
        pendingWorkItem?.cancel()
        pendingWorkItem = nil

        guard settings.isIdleOffEnabled else { return }

        let delay = TimeInterval(settings.idleOffDelaySeconds)
        guard delay > 0 else { return }

        // 設定秒数だけ入力がなければABCへ切り替える。
        let work = DispatchWorkItem { [weak self] in
            self?.imeController.requestSwitchToABC(reason: "最終入力後オフ")
        }
        pendingWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }
}
