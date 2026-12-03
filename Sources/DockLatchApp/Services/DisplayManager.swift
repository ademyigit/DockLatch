import AppKit
import CoreGraphics
import DockLatchCore
import Foundation

/// Tracks connected displays, their CoreGraphics bounds, and persistent UUID fingerprints.
@MainActor
final class DisplayManager {
    private(set) var displays: [DisplayDescriptor] = []
    private var screenObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private let onDisplaysChanged: @MainActor ([DisplayDescriptor], Bool) -> Void

    init(onDisplaysChanged: @escaping @MainActor ([DisplayDescriptor], Bool) -> Void) {
        self.onDisplaysChanged = onDisplaysChanged
    }

    func start() {
        reloadDisplays(fromWake: false)

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.reloadDisplays(fromWake: false)
            }
        }

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(700))
                self?.reloadDisplays(fromWake: true)
            }
        }
    }

    func stop() {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
            self.screenObserver = nil
        }
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
            self.wakeObserver = nil
        }
    }

    func reloadDisplays(fromWake: Bool = false) {
        let mainID = CGMainDisplayID()
        let updated: [DisplayDescriptor] = NSScreen.screens.compactMap { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
                return nil
            }
            let displayID = CGDirectDisplayID(number.uint32Value)
            let bounds = CGDisplayBounds(displayID)
            let uuidString: String? = {
                guard let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else {
                    return nil
                }
                return CFUUIDCreateString(kCFAllocatorDefault, uuid) as String?
            }()

            let name = screen.localizedName
            let identifier = DisplayIdentifier(
                uuid: uuidString,
                vendorNumber: CGDisplayVendorNumber(displayID),
                modelNumber: CGDisplayModelNumber(displayID),
                serialNumber: CGDisplaySerialNumber(displayID),
                isBuiltIn: CGDisplayIsBuiltin(displayID) != 0,
                lastKnownName: name
            )

            return DisplayDescriptor(
                id: displayID,
                identifier: identifier,
                name: name,
                bounds: bounds,
                isMain: displayID == mainID
            )
        }

        displays = updated
        onDisplaysChanged(updated, fromWake)
    }
}
