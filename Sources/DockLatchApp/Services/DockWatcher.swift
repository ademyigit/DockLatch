import AppKit
import ApplicationServices
import Foundation

/// Event-driven Accessibility observer on `com.apple.dock` that notices
/// whenever the Dock moves or resizes (near-0% idle CPU).
@MainActor
final class DockWatcher {
    nonisolated(unsafe) private var observer: AXObserver?
    nonisolated(unsafe) private var observedElement: AXUIElement?
    private var launchObserver: NSObjectProtocol?
    private var debounceTask: Task<Void, Never>?
    private let onDockLayoutChanged: @MainActor () -> Void

    init(onDockLayoutChanged: @escaping @MainActor () -> Void) {
        self.onDockLayoutChanged = onDockLayoutChanged
    }

    deinit {
        if let observer {
            if let observedElement {
                AXObserverRemoveNotification(observer, observedElement, kAXMovedNotification as CFString)
                AXObserverRemoveNotification(observer, observedElement, kAXResizedNotification as CFString)
            }
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
    }

    func start() {
        attachToDockProcess()

        if launchObserver == nil {
            launchObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didLaunchApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                      app.bundleIdentifier == "com.apple.dock" else {
                    return
                }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(500))
                    self?.attachToDockProcess()
                    self?.scheduleLayoutCallback()
                }
            }
        }
    }

    func stop() {
        debounceTask?.cancel()
        debounceTask = nil
        detachObserver()

        if let launchObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(launchObserver)
            self.launchObserver = nil
        }
    }

    func attachToDockProcess() {
        detachObserver()

        guard AXIsProcessTrusted(),
              let dockApp = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else {
            return
        }

        let pid = dockApp.processIdentifier
        var createdObserver: AXObserver?
        guard AXObserverCreate(pid, dockAXObserverCallback, &createdObserver) == .success,
              let axObserver = createdObserver else {
            return
        }

        let appElement = AXUIElementCreateApplication(pid)
        let targetElement = findDockListElement(in: appElement) ?? appElement
        let refcon = Unmanaged.passUnretained(self).toOpaque()

        AXObserverAddNotification(axObserver, targetElement, kAXMovedNotification as CFString, refcon)
        AXObserverAddNotification(axObserver, targetElement, kAXResizedNotification as CFString, refcon)

        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(axObserver), .commonModes)

        observer = axObserver
        observedElement = targetElement
    }

    private func detachObserver() {
        if let observer {
            if let observedElement {
                AXObserverRemoveNotification(observer, observedElement, kAXMovedNotification as CFString)
                AXObserverRemoveNotification(observer, observedElement, kAXResizedNotification as CFString)
            }
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        observedElement = nil
    }

    private func findDockListElement(in appElement: AXUIElement) -> AXUIElement? {
        var childrenRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElement, kAXChildrenAttribute as CFString, &childrenRef) == .success,
              let children = childrenRef as? [AXUIElement] else {
            return nil
        }
        for child in children {
            var roleRef: CFTypeRef?
            if AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleRef) == .success,
               let role = roleRef as? String,
               role == "AXList" {
                return child
            }
        }
        return nil
    }

    fileprivate func scheduleLayoutCallback() {
        debounceTask?.cancel()
        debounceTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled else { return }
            self?.onDockLayoutChanged()
        }
    }
}

private func dockAXObserverCallback(
    observer: AXObserver,
    element: AXUIElement,
    notification: CFString,
    refcon: UnsafeMutableRawPointer?
) {
    guard let refcon else { return }
    let watcher = Unmanaged<DockWatcher>.fromOpaque(refcon).takeUnretainedValue()
    Task { @MainActor in
        watcher.scheduleLayoutCallback()
    }
}
