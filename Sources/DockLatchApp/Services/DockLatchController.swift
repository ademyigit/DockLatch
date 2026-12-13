import AppKit
import DockLatchCore
import Foundation
import Observation

@Observable
@MainActor
final class DockLatchController {
    private enum DefaultsKey {
        static let isEnabled = "docklatch.isEnabled"
        static let lockMode = "docklatch.lockMode"
        static let bypassModifier = "docklatch.bypassModifier"
        static let guardThickness = "docklatch.guardThickness"
        static let globalHotKeyEnabled = "docklatch.globalHotKeyEnabled"
        static let language = "docklatch.language"
        static let lockedDisplayIdentifier = "docklatch.lockedDisplayIdentifier"
        static let setupProfiles = "docklatch.setupProfiles"
    }

    // MARK: - Observable UI State

    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: DefaultsKey.isEnabled)
            syncEngineAndGuard()
        }
    }

    var lockMode: LockMode {
        didSet {
            UserDefaults.standard.set(lockMode.rawValue, forKey: DefaultsKey.lockMode)
            syncEngineAndGuard()
        }
    }

    var bypassModifier: BypassModifier {
        didSet {
            UserDefaults.standard.set(bypassModifier.rawValue, forKey: DefaultsKey.bypassModifier)
            syncEngineAndGuard()
        }
    }

    var guardThickness: Double {
        didSet {
            let clamped = min(
                max(guardThickness, Double(GuardConfiguration.minGuardThickness)),
                Double(GuardConfiguration.maxGuardThickness)
            )
            if clamped != guardThickness {
                guardThickness = clamped
                return
            }
            UserDefaults.standard.set(clamped, forKey: DefaultsKey.guardThickness)
            syncEngineAndGuard()
        }
    }

    var isGlobalHotKeyEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isGlobalHotKeyEnabled, forKey: DefaultsKey.globalHotKeyEnabled)
            hotKeyManager.setEnabled(isGlobalHotKeyEnabled)
        }
    }

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: DefaultsKey.language)
        }
    }

    private(set) var displays: [DisplayDescriptor] = []
    private(set) var savedLockedIdentifier: DisplayIdentifier?
    private(set) var setupProfiles: [String: DisplayIdentifier] = [:]
    private(set) var currentDockDisplayID: UInt32?
    private(set) var dockOrientation: DockOrientation = .bottom
    private(set) var isAutoHideEnabled: Bool = false
    private(set) var displaysHaveSeparateSpaces: Bool = true
    private(set) var isAccessibilityTrusted: Bool = false
    private(set) var isEventTapRunning: Bool = false
    private(set) var loginItemStatus: LoginItemManager.Status = .disabled

    // MARK: - Derived State

    var strings: AppStrings {
        AppStrings(language: language)
    }

    /// Resolves the target display for the current monitor arrangement:
    /// 1. Per-setup profile match (e.g., Home 2-monitor vs Office 3-monitor setup)
    /// 2. Last saved single display match
    /// 3. Primary display fallback
    var resolvedLockedDisplay: DisplayDescriptor? {
        let setupKey = DisplaySetupFingerprint.key(for: displays)
        if let profileTarget = setupProfiles[setupKey],
           let matched = profileTarget.bestMatch(in: displays) {
            return matched
        }
        if let saved = savedLockedIdentifier,
           let matched = saved.bestMatch(in: displays) {
            return matched
        }
        return displays.first(where: { $0.isMain }) ?? displays.first
    }

    var isSavedDisplayDisconnected: Bool {
        guard let saved = savedLockedIdentifier else { return false }
        let setupKey = DisplaySetupFingerprint.key(for: displays)
        if let profileTarget = setupProfiles[setupKey],
           profileTarget.bestMatch(in: displays) != nil {
            return false
        }
        return saved.bestMatch(in: displays) == nil
    }

    var isTargetEdgeObstructed: Bool {
        guard displays.count > 1,
              let target = resolvedLockedDisplay else {
            return false
        }
        return DisplayGeometry.relocationPoint(
            for: target,
            edge: dockOrientation,
            among: displays
        ) == nil
    }

    var isEventTapBlocked: Bool {
        isEnabled && isAccessibilityTrusted && lockMode == .hybrid && displays.count > 1 && !isEventTapRunning
    }

    var menuBarSymbolName: String {
        if !isAccessibilityTrusted || isEventTapBlocked {
            return "exclamationmark.triangle.fill"
        }
        let preferred = isEnabled ? "lock.display" : "lock.open.display"
        if NSImage(systemSymbolName: preferred, accessibilityDescription: nil) != nil {
            return preferred
        }
        return isEnabled ? "lock.fill" : "lock.open.fill"
    }

    var statusSummaryText: String {
        if !isAccessibilityTrusted {
            return strings.statusPermissionNeeded
        }
        if !isEnabled {
            return strings.statusPaused
        }
        if displays.count <= 1 {
            return strings.statusSingleDisplay
        }
        if let target = resolvedLockedDisplay {
            return "\(strings.statusLockedPrefix) \(target.name)"
        }
        return strings.statusPaused
    }

    // MARK: - Services

    private var permissionManager: PermissionManager!
    private var displayManager: DisplayManager!
    private let edgeGuardTap = EdgeGuardTap()
    private let dockRelocator = DockRelocator()
    private var dockWatcher: DockWatcher!
    private var hotKeyManager: GlobalHotKeyManager!
    private let loginItemManager = LoginItemManager()

    private var isStarted = false

    init() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: DefaultsKey.isEnabled) == nil {
            self.isEnabled = true
        } else {
            self.isEnabled = defaults.bool(forKey: DefaultsKey.isEnabled)
        }

        if let rawMode = defaults.string(forKey: DefaultsKey.lockMode),
           let parsedMode = LockMode(rawValue: rawMode) {
            self.lockMode = parsedMode
        } else {
            self.lockMode = .hybrid
        }

        if let rawBypass = defaults.string(forKey: DefaultsKey.bypassModifier),
           let parsedBypass = BypassModifier(rawValue: rawBypass) {
            self.bypassModifier = parsedBypass
        } else {
            self.bypassModifier = .option
        }

        if defaults.object(forKey: DefaultsKey.guardThickness) == nil {
            self.guardThickness = Double(GuardConfiguration.defaultGuardThickness)
        } else {
            let stored = defaults.double(forKey: DefaultsKey.guardThickness)
            self.guardThickness = min(
                max(stored, Double(GuardConfiguration.minGuardThickness)),
                Double(GuardConfiguration.maxGuardThickness)
            )
        }

        if defaults.object(forKey: DefaultsKey.globalHotKeyEnabled) == nil {
            self.isGlobalHotKeyEnabled = true
        } else {
            self.isGlobalHotKeyEnabled = defaults.bool(forKey: DefaultsKey.globalHotKeyEnabled)
        }

        if let rawLang = defaults.string(forKey: DefaultsKey.language),
           let parsedLang = AppLanguage(rawValue: rawLang) {
            self.language = parsedLang
        } else {
            self.language = .system
        }

        if let data = defaults.data(forKey: DefaultsKey.lockedDisplayIdentifier),
           let decoded = try? JSONDecoder().decode(DisplayIdentifier.self, from: data) {
            self.savedLockedIdentifier = decoded
        }

        if let profilesData = defaults.data(forKey: DefaultsKey.setupProfiles),
           let decodedProfiles = try? JSONDecoder().decode([String: DisplayIdentifier].self, from: profilesData) {
            self.setupProfiles = decodedProfiles
        }

        self.permissionManager = PermissionManager { [weak self] trusted in
            self?.handleTrustChange(trusted)
        }

        self.displayManager = DisplayManager { [weak self] updatedDisplays, fromWake in
            self?.handleDisplaysChanged(updatedDisplays, fromWake: fromWake)
        }

        self.dockWatcher = DockWatcher { [weak self] in
            self?.handleDockLayoutChanged()
        }

        self.hotKeyManager = GlobalHotKeyManager { [weak self] in
            self?.toggleLock()
        }
    }

    func start() {
        guard !isStarted else { return }
        isStarted = true

        isAccessibilityTrusted = permissionManager.isTrusted
        permissionManager.startMonitoring()
        displayManager.start()
        hotKeyManager.setEnabled(isGlobalHotKeyEnabled)
        refreshLoginItemStatus()
        refreshDockEnvironment()

        if savedLockedIdentifier == nil,
           let initialDisplay = displays.first(where: { $0.id == currentDockDisplayID }) ?? displays.first(where: { $0.isMain }) {
            persistLockedIdentifier(initialDisplay.identifier)
        }

        syncEngineAndGuard()

        if isAccessibilityTrusted {
            dockWatcher.start()
        }
    }

    func stop() {
        guard isStarted else { return }
        isStarted = false
        hotKeyManager.unregister()
        dockRelocator.cancel()
        edgeGuardTap.stop()
        dockWatcher.stop()
        displayManager.stop()
        permissionManager.stopMonitoring()
    }

    // MARK: - User Actions

    func toggleLock() {
        isEnabled.toggle()
    }

    func lockToDisplay(_ display: DisplayDescriptor) {
        persistLockedIdentifier(display.identifier)
        if !isEnabled {
            isEnabled = true
        } else {
            syncEngineAndGuard()
        }

        refreshDockEnvironment()
        if isAccessibilityTrusted, displays.count > 1, currentDockDisplayID != display.id {
            relocateDock(to: display, isManual: true)
        }
    }

    func bringDockToLockedDisplay() {
        guard isAccessibilityTrusted, let target = resolvedLockedDisplay else { return }
        relocateDock(to: target, isManual: true)
    }

    func requestAccessibilityPermission() {
        permissionManager.requestAccessibilityPrompt()
    }

    var appVersionLabel: String {
        let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.1.2"
        return "v\(shortVersion)"
    }

    func openAccessibilitySettings() {
        permissionManager.openAccessibilitySettings()
    }

    func openReleasesPage() {
        if let url = URL(string: "https://github.com/ademyigit/DockLatch/releases/latest") {
            NSWorkspace.shared.open(url)
        }
    }

    func retryEventTap() {
        permissionManager.refresh()
        syncEngineAndGuard()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        loginItemManager.setEnabled(enabled)
        loginItemStatus = loginItemManager.status
    }

    func openLoginItemsSettings() {
        loginItemManager.openSystemSettings()
    }

    func refreshLoginItemStatus() {
        loginItemManager.refresh()
        loginItemStatus = loginItemManager.status
    }

    func quitApp() {
        stop()
        NSApplication.shared.terminate(nil)
    }

    // MARK: - Internal Coordination

    private func persistLockedIdentifier(_ identifier: DisplayIdentifier) {
        savedLockedIdentifier = identifier
        if let data = try? JSONEncoder().encode(identifier) {
            UserDefaults.standard.set(data, forKey: DefaultsKey.lockedDisplayIdentifier)
        }

        if displays.count > 1 {
            let setupKey = DisplaySetupFingerprint.key(for: displays)
            setupProfiles[setupKey] = identifier
            if let profilesData = try? JSONEncoder().encode(setupProfiles) {
                UserDefaults.standard.set(profilesData, forKey: DefaultsKey.setupProfiles)
            }
        }
    }

    private func handleTrustChange(_ trusted: Bool) {
        isAccessibilityTrusted = trusted
        if trusted {
            dockWatcher.start()
            syncEngineAndGuard()
            enforceLockIfDrifted()
        } else {
            dockRelocator.cancel()
            edgeGuardTap.stop()
            isEventTapRunning = false
            dockWatcher.stop()
        }
    }

    private func handleDisplaysChanged(_ updatedDisplays: [DisplayDescriptor], fromWake: Bool) {
        displays = updatedDisplays
        refreshDockEnvironment()
        syncEngineAndGuard()

        if isEnabled, isAccessibilityTrusted, displays.count > 1 {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(fromWake ? 500 : 300))
                self?.refreshDockEnvironment()
                self?.enforceLockIfDrifted()
            }
        }
    }

    private func handleDockLayoutChanged() {
        refreshDockEnvironment()
        syncEngineAndGuard()
        enforceLockIfDrifted()
    }

    private func refreshDockEnvironment() {
        let env = DockPositionDetector.readEnvironment(displays: displays)
        dockOrientation = env.orientation
        isAutoHideEnabled = env.isAutoHideEnabled
        displaysHaveSeparateSpaces = env.displaysHaveSeparateSpaces
        currentDockDisplayID = env.currentDockDisplayID
    }

    private func syncEngineAndGuard() {
        let config = GuardConfiguration(
            isEnabled: isEnabled && isAccessibilityTrusted,
            lockMode: lockMode,
            lockedDisplayID: resolvedLockedDisplay?.id,
            dockOrientation: dockOrientation,
            guardThickness: CGFloat(guardThickness),
            bypassModifier: bypassModifier,
            isRelocating: false,
            displays: displays
        )
        edgeGuardTap.updateConfiguration(config)

        let shouldRunTap = isEnabled && isAccessibilityTrusted && lockMode == .hybrid && displays.count > 1
        if shouldRunTap {
            if !edgeGuardTap.isRunning {
                isEventTapRunning = edgeGuardTap.start()
            } else {
                isEventTapRunning = true
            }
        } else {
            if edgeGuardTap.isRunning {
                edgeGuardTap.stop()
            }
            isEventTapRunning = false
        }
    }

    private func enforceLockIfDrifted() {
        guard isEnabled,
              isAccessibilityTrusted,
              displaysHaveSeparateSpaces,
              displays.count > 1,
              let target = resolvedLockedDisplay,
              let current = currentDockDisplayID,
              current != target.id else {
            return
        }

        relocateDock(to: target, isManual: false)
    }

    private func relocateDock(to target: DisplayDescriptor, isManual: Bool) {
        dockRelocator.relocate(
            to: target,
            displays: displays,
            orientation: dockOrientation,
            isManual: isManual,
            onRelocatingChanged: { [weak self] relocating in
                self?.edgeGuardTap.setRelocating(relocating)
            },
            onCompleted: { [weak self] in
                self?.refreshDockEnvironment()
            }
        )
    }
}
