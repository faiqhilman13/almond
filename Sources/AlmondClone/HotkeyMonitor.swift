import AppKit
import Carbon.HIToolbox

final class HotkeyMonitor {
    private let onBegin: () -> Void
    private let onEnd: () -> Void
    private let onUnavailable: (String) -> Void
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isPressed = false

    init(
        onBegin: @escaping () -> Void,
        onEnd: @escaping () -> Void,
        onUnavailable: @escaping (String) -> Void
    ) {
        self.onBegin = onBegin
        self.onEnd = onEnd
        self.onUnavailable = onUnavailable
    }

    func start() {
        guard eventTap == nil else { return }
        Diagnostics.log("Starting hotkey monitor")

        let mask = (1 << CGEventType.flagsChanged.rawValue)
            | (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.keyUp.rawValue)

        let callback: CGEventTapCallBack = { proxy, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(refcon).takeUnretainedValue()
            return monitor.handle(proxy: proxy, type: type, event: event)
        }

        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: callback,
            userInfo: refcon
        ) else {
            let message = "Keyboard permission needed: enable Almond Clone in Accessibility and Input Monitoring"
            Diagnostics.log("Failed to create event tap; Accessibility/Input Monitoring permission likely missing")
            onUnavailable(message)
            Permissions.requestAccessibility()
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        if let runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        CGEvent.tapEnable(tap: tap, enable: true)
        Diagnostics.log("Hotkey monitor started")
    }

    private func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        switch type {
        case .flagsChanged:
            let fnDown = event.flags.contains(.maskSecondaryFn)
            Diagnostics.log("flagsChanged fnDown=\(fnDown) rawFlags=\(event.flags.rawValue)")
            updatePressed(fnDown)
            return Unmanaged.passUnretained(event)

        case .keyDown, .keyUp:
            if isFallbackShortcut(event) {
                Diagnostics.log("fallback shortcut \(type == .keyDown ? "down" : "up")")
                updatePressed(type == .keyDown)
                return nil
            }
            return Unmanaged.passUnretained(event)

        default:
            return Unmanaged.passUnretained(event)
        }
    }

    private func isFallbackShortcut(_ event: CGEvent) -> Bool {
        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        guard keyCode == CGKeyCode(kVK_Space) else { return false }

        let flags = event.flags
        return flags.contains(.maskCommand) && flags.contains(.maskShift)
    }

    private func updatePressed(_ pressed: Bool) {
        guard pressed != isPressed else { return }
        isPressed = pressed

        if pressed {
            Diagnostics.log("hotkey begin")
            onBegin()
        } else {
            Diagnostics.log("hotkey end")
            onEnd()
        }
    }
}
