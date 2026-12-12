import AppKit
import ApplicationServices
import Foundation

/// Monitors macOS Accessibility / Device Control & Data Access trust state.
/// macOS does not emit a notification when TCC permission is revoked at runtime,
/// so lightweight polling ensures `CGEventTap` is torn down safely if revoked.
@MainActor
final class PermissionManager {
    private(set) var isTrusted: Bool = AXIsProcessTrusted()
    private var timer: Timer?
    private let onTrustChange: @MainActor (Bool) -> Void

    init(onTrustChange: @escaping @MainActor (Bool) -> Void) {
        self.onTrustChange = onTrustChange
    }

    func startMonitoring() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        let trusted = AXIsProcessTrusted()
        if trusted != isTrusted {
            isTrusted = trusted
            onTrustChange(trusted)
        }
    }

    func requestAccessibilityPrompt() {
        let promptKey = "AXTrustedCheckOptionPrompt" as CFString
        let options = [promptKey: kCFBooleanTrue!] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        if trusted != isTrusted {
            isTrusted = trusted
            onTrustChange(trusted)
        }
        // On macOS 27+, the system prompt may be suppressed; open System Settings directly
        // so clicking "Request Access" always leads the user to the right toggle.
        if !trusted {
            openAccessibilitySettings()
        }
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
