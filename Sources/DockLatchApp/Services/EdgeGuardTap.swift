import CoreGraphics
import DockLatchCore
import Foundation
import os

/// Runs a low-latency `CGEventTap` on a dedicated high-priority background CFRunLoop
/// to prevent mouse edge pushes on non-locked displays from summoning the macOS Dock.
///
/// Security & Privacy:
/// - Subscribes ONLY to pointer movement/drag events (`mouseMoved`, `*MouseDragged`).
/// - Never intercepts keyboard events (`keyDown` / `keyUp`).
/// - Retains `self` across the active tap lifetime so C callbacks can never dangle.
final class EdgeGuardTap: @unchecked Sendable {
    private let configLock = OSAllocatedUnfairLock(initialState: GuardConfiguration())
    private let stateLock = NSLock()

    private var _isRunning: Bool = false
    private var _runLoop: CFRunLoop?
    private var _tap: CFMachPort?
    private var _source: CFRunLoopSource?

    deinit {
        stop()
    }

    var isRunning: Bool {
        stateLock.withLock { _isRunning }
    }

    func updateConfiguration(_ configuration: GuardConfiguration) {
        configLock.withLock { $0 = configuration }
    }

    func setRelocating(_ relocating: Bool) {
        configLock.withLock { $0 = $0.withRelocating(relocating) }
    }

    func start() -> Bool {
        if stateLock.withLock({ _isRunning }) { return true }

        let readySemaphore = DispatchSemaphore(value: 0)
        let startedBox = OSAllocatedUnfairLock(initialState: false)

        // Retain `self` for the entire lifetime of the event tap thread to prevent any
        // use-after-free in the C callback even if the owner releases its reference.
        let retainedSelf = Unmanaged.passRetained(self)

        let thread = Thread {
            let instance = retainedSelf.takeUnretainedValue()
            defer {
                retainedSelf.release()
            }

            let eventMask: CGEventMask =
                (1 << CGEventType.mouseMoved.rawValue) |
                (1 << CGEventType.leftMouseDragged.rawValue) |
                (1 << CGEventType.rightMouseDragged.rawValue) |
                (1 << CGEventType.otherMouseDragged.rawValue)

            let userInfo = retainedSelf.toOpaque()

            let createdTap = CGEvent.tapCreate(
                tap: .cghidEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: eventMask,
                callback: edgeGuardEventCallback,
                userInfo: userInfo
            ) ?? CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: eventMask,
                callback: edgeGuardEventCallback,
                userInfo: userInfo
            )

            guard let tap = createdTap,
                  let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0),
                  let currentRunLoop = CFRunLoopGetCurrent() else {
                startedBox.withLock { $0 = false }
                readySemaphore.signal()
                return
            }

            instance.stateLock.withLock {
                instance._isRunning = true
                instance._runLoop = currentRunLoop
                instance._tap = tap
                instance._source = source
            }

            CFRunLoopAddSource(currentRunLoop, source, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)

            startedBox.withLock { $0 = true }
            readySemaphore.signal()

            CFRunLoopRun()

            // Cleanup once CFRunLoopStop is called; invalidate tap before releasing `retainedSelf`.
            CGEvent.tapEnable(tap: tap, enable: false)
            CFRunLoopRemoveSource(currentRunLoop, source, .commonModes)
            CFMachPortInvalidate(tap)

            instance.stateLock.withLock {
                instance._isRunning = false
                instance._runLoop = nil
                instance._tap = nil
                instance._source = nil
            }
        }

        thread.name = "io.github.docklatch.EdgeGuardTap"
        thread.qualityOfService = .userInteractive
        thread.start()

        _ = readySemaphore.wait(timeout: .now() + 2.0)
        return startedBox.withLock { $0 }
    }

    func stop() {
        let runLoop = stateLock.withLock { _runLoop }
        if let runLoop {
            CFRunLoopStop(runLoop)
        }
    }

    fileprivate func handleEvent(
        proxy: CGEventTapProxy,
        type: CGEventType,
        event: CGEvent
    ) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            let tap = stateLock.withLock { _tap }
            if let tap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        let config = configLock.withLock { $0 }
        let location = event.location
        let deltaX = event.getDoubleValueField(.mouseEventDeltaX)
        let deltaY = event.getDoubleValueField(.mouseEventDeltaY)
        let modifiers = Self.mapModifiers(event.flags)

        let decision = EdgeGuardEngine.evaluate(
            location: location,
            deltaX: deltaX,
            deltaY: deltaY,
            activeModifiers: modifiers,
            config: config
        )

        switch decision {
        case .allow:
            return Unmanaged.passUnretained(event)

        case let .clamp(clampedLocation, zeroDeltaX, zeroDeltaY, needsWarp):
            if zeroDeltaX {
                event.setDoubleValueField(.mouseEventDeltaX, value: 0)
                event.setIntegerValueField(.mouseEventDeltaX, value: 0)
            }
            if zeroDeltaY {
                event.setDoubleValueField(.mouseEventDeltaY, value: 0)
                event.setIntegerValueField(.mouseEventDeltaY, value: 0)
            }
            event.location = clampedLocation

            if needsWarp {
                CGWarpMouseCursorPosition(clampedLocation)
                CGAssociateMouseAndMouseCursorPosition(1)
            }
            return Unmanaged.passUnretained(event)
        }
    }

    private static func mapModifiers(_ flags: CGEventFlags) -> ModifierFlags {
        var result: ModifierFlags = []
        if flags.contains(.maskAlternate) { result.insert(.option) }
        if flags.contains(.maskControl) { result.insert(.control) }
        if flags.contains(.maskShift) { result.insert(.shift) }
        if flags.contains(.maskCommand) { result.insert(.command) }
        return result
    }
}

private func edgeGuardEventCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    refcon: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let refcon else {
        return Unmanaged.passUnretained(event)
    }
    let tap = Unmanaged<EdgeGuardTap>.fromOpaque(refcon).takeUnretainedValue()
    return tap.handleEvent(proxy: proxy, type: type, event: event)
}
