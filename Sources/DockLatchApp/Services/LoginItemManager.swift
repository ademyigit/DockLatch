import Foundation
import ServiceManagement

/// Manages macOS Launch at Login registration via `SMAppService.mainApp`.
@MainActor
final class LoginItemManager {
    enum Status: Equatable {
        case enabled
        case requiresApproval
        case disabled
        case unavailable
    }

    private(set) var status: Status = .disabled

    func refresh() {
        guard Bundle.main.bundleURL.pathExtension == "app" else {
            status = .unavailable
            return
        }

        switch SMAppService.mainApp.status {
        case .enabled:
            status = .enabled
        case .requiresApproval:
            status = .requiresApproval
        case .notRegistered, .notFound:
            status = .disabled
        @unknown default:
            status = .disabled
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard Bundle.main.bundleURL.pathExtension == "app" else {
            status = .unavailable
            return
        }

        do {
            if enabled {
                try SMAppService.mainApp.register()
                if SMAppService.mainApp.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                }
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Keep UI synchronized with actual OS registration state on failure.
        }
        refresh()
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
