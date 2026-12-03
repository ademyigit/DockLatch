import CoreGraphics
import DockLatchCore
import Foundation

/// Relocates the macOS Dock to a target display by synthesizing a brief,
/// unobtrusive edge-push gesture and immediately restoring the user's cursor.
@MainActor
final class DockRelocator {
    private var activeTask: Task<Void, Never>?
    private var lastAutoRelocationTime: Date = .distantPast
    private let autoCooldownSeconds: TimeInterval = 1.5

    func cancel() {
        activeTask?.cancel()
        activeTask = nil
    }

    func relocate(
        to target: DisplayDescriptor,
        displays: [DisplayDescriptor],
        orientation: DockOrientation,
        isManual: Bool,
        onRelocatingChanged: @escaping @MainActor (Bool) -> Void,
        onCompleted: @escaping @MainActor () -> Void
    ) {
        guard displays.count > 1 else {
            onCompleted()
            return
        }

        if !isManual {
            let elapsed = Date().timeIntervalSince(lastAutoRelocationTime)
            guard elapsed >= autoCooldownSeconds else { return }
            lastAutoRelocationTime = Date()
        }

        guard let edgePoint = DisplayGeometry.relocationPoint(
            for: target,
            edge: orientation,
            among: displays
        ) else {
            onCompleted()
            return
        }

        activeTask?.cancel()
        activeTask = Task { @MainActor in
            // Wait briefly if the user is mid-drag or clicking so we never disrupt mouse actions.
            var buttonsReleased = false
            for _ in 0..<4 {
                if Task.isCancelled { return }
                let leftDown = CGEventSource.buttonState(.combinedSessionState, button: .left)
                let rightDown = CGEventSource.buttonState(.combinedSessionState, button: .right)
                if !leftDown && !rightDown {
                    buttonsReleased = true
                    break
                }
                try? await Task.sleep(for: .milliseconds(250))
            }

            // Never hijack an active drag-and-drop operation during automatic recovery.
            if !buttonsReleased && !isManual {
                onCompleted()
                return
            }

            if Task.isCancelled { return }

            let savedCursorPosition = CGEvent(source: nil)?.location
            onRelocatingChanged(true)
            defer {
                if let savedCursorPosition {
                    CGWarpMouseCursorPosition(savedCursorPosition)
                    CGAssociateMouseAndMouseCursorPosition(1)
                }
                onRelocatingChanged(false)
                onCompleted()
            }

            CGWarpMouseCursorPosition(edgePoint)
            CGAssociateMouseAndMouseCursorPosition(1)

            let pushDeltaX: Int64 = {
                switch orientation {
                case .left: return -16
                case .right: return 16
                case .bottom: return 0
                }
            }()
            let pushDeltaY: Int64 = orientation == .bottom ? 16 : 0

            for step in 0..<18 {
                if Task.isCancelled { return }

                if let moveEvent = CGEvent(
                    mouseEventSource: nil,
                    mouseType: .mouseMoved,
                    mouseCursorPosition: edgePoint,
                    mouseButton: .left
                ) {
                    moveEvent.setIntegerValueField(.mouseEventDeltaX, value: pushDeltaX)
                    moveEvent.setIntegerValueField(.mouseEventDeltaY, value: pushDeltaY)
                    moveEvent.setDoubleValueField(.mouseEventDeltaX, value: Double(pushDeltaX))
                    moveEvent.setDoubleValueField(.mouseEventDeltaY, value: Double(pushDeltaY))
                    moveEvent.post(tap: .cghidEventTap)
                }

                try? await Task.sleep(for: .milliseconds(25))

                if step >= 3,
                   DockPositionDetector.detectCurrentDockDisplayID(
                       displays: displays,
                       orientation: orientation
                   ) == target.id {
                    break
                }
            }
        }
    }
}
