// キー入力やマウス操作を監視する。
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
        startEventTap()
        settingsObserver = NotificationCenter.default.addObserver(
            forName: AppSettings.didChangeNotification,
            object: settings,
            queue: .main
        ) { [weak self] _ in
            self?.scheduleSwitchAfterIdle()
        }
        scheduleSwitchAfterIdle()
    }

    func stop() {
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

        if !CGPreflightListenEventAccess() {
            _ = CGRequestListenEventAccess()
        }

        let mask = [
            CGEventType.keyDown,
            .leftMouseDown,
            .rightMouseDown,
            .otherMouseDown,
            .scrollWheel
        ].reduce(CGEventMask(0)) { result, type in
            result | (1 << CGEventMask(type.rawValue))
        }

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
            CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    private func handleInputEvent() {
        DispatchQueue.main.async { [weak self] in
            self?.scheduleSwitchAfterIdle()
        }
    }

    private func scheduleSwitchAfterIdle() {
        pendingWorkItem?.cancel()
        pendingWorkItem = nil

        guard settings.isEnabled, settings.isIdleOffEnabled else { return }

        let delay = TimeInterval(settings.idleOffDelaySeconds)
        guard delay > 0 else { return }

        let work = DispatchWorkItem { [weak self] in
            self?.imeController.requestSwitchToABC(reason: "最終入力後オフ")
        }
        pendingWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }
}
