import AppKit
import SwiftUI

@main
struct DockLatchApp: App {
    @NSApplicationDelegateAdaptor(DockLatchAppDelegate.self) private var appDelegate
    private let controller: DockLatchController

    init() {
        let controller = DockLatchController()
        self.controller = controller
        controller.start()
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarPopoverView(controller: controller)
                .onAppear {
                    controller.refreshLoginItemStatus()
                    if controller.isEventTapBlocked || !controller.isAccessibilityTrusted {
                        controller.retryEventTap()
                    }
                }
        } label: {
            Image(systemName: controller.menuBarSymbolName)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class DockLatchAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Keep DockLatch strictly as a lightweight menu bar utility without a Dock icon.
        NSApp.setActivationPolicy(.accessory)
    }
}
