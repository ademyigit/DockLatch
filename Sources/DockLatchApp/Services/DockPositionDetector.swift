import AppKit
import ApplicationServices
import CoreGraphics
import DockLatchCore
import Foundation

struct DockEnvironmentSnapshot: Equatable, Sendable {
    let orientation: DockOrientation
    let isAutoHideEnabled: Bool
    let displaysHaveSeparateSpaces: Bool
    let currentDockDisplayID: UInt32?
}

/// Detects the current Dock orientation, auto-hide state, Spaces configuration,
/// and which display currently hosts the macOS Dock.
@MainActor
enum DockPositionDetector {

    static func readEnvironment(displays: [DisplayDescriptor]) -> DockEnvironmentSnapshot {
        let orientation = readOrientation()
        let isAutoHide = readAutoHide()
        let separateSpaces = readDisplaysHaveSeparateSpaces()
        let currentDisplay = detectCurrentDockDisplayID(displays: displays, orientation: orientation)

        return DockEnvironmentSnapshot(
            orientation: orientation,
            isAutoHideEnabled: isAutoHide,
            displaysHaveSeparateSpaces: separateSpaces,
            currentDockDisplayID: currentDisplay
        )
    }

    static func readOrientation() -> DockOrientation {
        let value = CFPreferencesCopyAppValue("orientation" as CFString, "com.apple.dock" as CFString) as? String
        return DockOrientation(defaultsValue: value)
    }

    static func readAutoHide() -> Bool {
        if let num = CFPreferencesCopyAppValue("autohide" as CFString, "com.apple.dock" as CFString) as? NSNumber {
            return num.boolValue
        }
        return false
    }

    /// In macOS `com.apple.spaces`, `spans-displays == true` means "Displays have separate Spaces" is OFF.
    static func readDisplaysHaveSeparateSpaces() -> Bool {
        if let num = CFPreferencesCopyAppValue("spans-displays" as CFString, "com.apple.spaces" as CFString) as? NSNumber {
            return !num.boolValue
        }
        return true
    }

    static func detectCurrentDockDisplayID(
        displays: [DisplayDescriptor],
        orientation: DockOrientation
    ) -> UInt32? {
        if let fromVisibleFrame = detectViaVisibleFrame(orientation: orientation) {
            return fromVisibleFrame
        }
        if let fromAX = detectViaDockAXList(displays: displays) {
            return fromAX
        }
        if let fromWindowList = detectViaDockWindowList(displays: displays) {
            return fromWindowList
        }
        return displays.first(where: { $0.isMain })?.id
    }

    private static func detectViaVisibleFrame(orientation: DockOrientation) -> UInt32? {
        for screen in NSScreen.screens {
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
                continue
            }
            let frame = screen.frame
            let visible = screen.visibleFrame

            switch orientation {
            case .bottom:
                if (visible.minY - frame.minY) > 4.0 {
                    return number.uint32Value
                }
            case .left:
                if (visible.minX - frame.minX) > 4.0 {
                    return number.uint32Value
                }
            case .right:
                if (frame.maxX - visible.maxX) > 4.0 {
                    return number.uint32Value
                }
            }
        }
        return nil
    }

    private static func detectViaDockAXList(displays: [DisplayDescriptor]) -> UInt32? {
        guard AXIsProcessTrusted(),
              let dockApp = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            return nil
        }

        let appElement = AXUIElementCreateApplication(dockApp.processIdentifier)
        var childrenRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElement, kAXChildrenAttribute as CFString, &childrenRef) == .success,
              let children = childrenRef as? [AXUIElement] else {
            return nil
        }

        for child in children {
            var roleRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleRef) == .success,
                  let role = roleRef as? String,
                  role == "AXList" else {
                continue
            }

            var posRef: CFTypeRef?
            var sizeRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(child, kAXPositionAttribute as CFString, &posRef) == .success,
                  AXUIElementCopyAttributeValue(child, kAXSizeAttribute as CFString, &sizeRef) == .success,
                  let posCF = posRef, CFGetTypeID(posCF) == AXValueGetTypeID(),
                  let sizeCF = sizeRef, CFGetTypeID(sizeCF) == AXValueGetTypeID() else {
                continue
            }

            let posAX = unsafeDowncast(posCF, to: AXValue.self)
            let sizeAX = unsafeDowncast(sizeCF, to: AXValue.self)

            var origin = CGPoint.zero
            var size = CGSize.zero
            guard AXValueGetValue(posAX, .cgPoint, &origin),
                  AXValueGetValue(sizeAX, .cgSize, &size),
                  size.width > 0 || size.height > 0 else {
                continue
            }

            let center = CGPoint(x: origin.x + size.width / 2.0, y: origin.y + size.height / 2.0)
            return nearestDisplayID(to: center, in: displays)
        }

        return nil
    }

    private static func detectViaDockWindowList(displays: [DisplayDescriptor]) -> UInt32? {
        let dockLayer = Int(CGWindowLevelForKey(.dockWindow))
        guard let windowInfo = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }

        for info in windowInfo {
            guard let owner = info[kCGWindowOwnerName as String] as? String,
                  owner == "Dock",
                  let layer = info[kCGWindowLayer as String] as? Int,
                  layer == dockLayer,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: boundsDict),
                  rect.width > 40, rect.height > 20 else {
                continue
            }
            let center = CGPoint(x: rect.midX, y: rect.midY)
            return nearestDisplayID(to: center, in: displays)
        }

        return nil
    }

    private static func nearestDisplayID(to point: CGPoint, in displays: [DisplayDescriptor]) -> UInt32? {
        if let containing = DisplayGeometry.displayContaining(point: point, in: displays) {
            return containing.id
        }

        return displays.min { lhs, rhs in
            squaredDistance(from: point, to: lhs.bounds) < squaredDistance(from: point, to: rhs.bounds)
        }?.id
    }

    private static func squaredDistance(from point: CGPoint, to rect: CGRect) -> CGFloat {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return dx * dx + dy * dy
    }
}
