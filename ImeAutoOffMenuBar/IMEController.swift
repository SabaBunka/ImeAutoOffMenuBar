// TISSelectInputSourceを使ってABC、US、ASCII対応入力ソースの順に切り替える。
// デバウンスで連続イベントを抑制する。
import Foundation
import Carbon

final class IMEController {
    private var pendingWorkItem: DispatchWorkItem?
    private var requestToken: UInt64 = 0
    private let debounceInterval: TimeInterval = 0.08

    func requestSwitchToABC(reason: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }

            self.requestToken &+= 1
            let currentToken = self.requestToken

            self.pendingWorkItem?.cancel()

            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                guard currentToken == self.requestToken else { return }
                _ = self.switchToABCInputSource()
            }

            self.pendingWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + self.debounceInterval, execute: work)
        }
    }

    @discardableResult
    private func switchToABCInputSource() -> Bool {
        if let abc = findInputSource(by: "com.apple.keylayout.ABC") {
            return TISSelectInputSource(abc) == noErr
        }

        if let us = findInputSource(by: "com.apple.keylayout.US") {
            return TISSelectInputSource(us) == noErr
        }

        if let fallbackAscii = findAnyASCIICapableKeyboardLayout() {
            return TISSelectInputSource(fallbackAscii) == noErr
        }

        return false
    }

    private func findInputSource(by sourceID: String) -> TISInputSource? {
        let filter: [CFString: Any] = [
            kTISPropertyInputSourceID: sourceID
        ]

        guard let list = TISCreateInputSourceList(filter as CFDictionary, false)?
            .takeRetainedValue() as? [TISInputSource] else {
            return nil
        }

        return list.first
    }

    private func findAnyASCIICapableKeyboardLayout() -> TISInputSource? {
        guard let list = TISCreateInputSourceList(nil, false)?
            .takeRetainedValue() as? [TISInputSource] else {
            return nil
        }

        for source in list {
            guard let category = TISGetInputSourceProperty(source, kTISPropertyInputSourceCategory) else {
                continue
            }
            let categoryValue = Unmanaged<CFString>.fromOpaque(category).takeUnretainedValue() as String
            guard categoryValue == (kTISCategoryKeyboardInputSource as String) else {
                continue
            }

            guard let asciiCapable = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsASCIICapable) else {
                continue
            }
            let isASCII = Unmanaged<CFBoolean>.fromOpaque(asciiCapable).takeUnretainedValue()
            if CFBooleanGetValue(isASCII) {
                return source
            }
        }

        return nil
    }
}
