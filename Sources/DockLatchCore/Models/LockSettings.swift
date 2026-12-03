import CoreGraphics
import Foundation

/// Strategy used to prevent the Dock from moving to non-locked displays.
public enum LockMode: String, Codable, CaseIterable, Sendable {
    /// Preventive edge guard + reactive auto-recovery.
    case hybrid
    /// Never constrains cursor movement; pulls the Dock back if it moves.
    case reactiveOnly
}

/// User-configurable modifier key that temporarily bypasses the Dock lock while held.
public enum BypassModifier: String, Codable, CaseIterable, Identifiable, Sendable {
    case none
    case option
    case control
    case shift
    case command

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .none: return "—"
        case .option: return "⌥"
        case .control: return "⌃"
        case .shift: return "⇧"
        case .command: return "⌘"
        }
    }

    public func isActive(in flags: ModifierFlags) -> Bool {
        switch self {
        case .none: return false
        case .option: return flags.contains(.option)
        case .control: return flags.contains(.control)
        case .shift: return flags.contains(.shift)
        case .command: return flags.contains(.command)
        }
    }
}

/// Pure, platform-agnostic modifier bitmask so `DockLatchCore` stays decoupled from `CGEventFlags`.
public struct ModifierFlags: OptionSet, Sendable, Equatable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let option = ModifierFlags(rawValue: 1 << 0)
    public static let control = ModifierFlags(rawValue: 1 << 1)
    public static let shift = ModifierFlags(rawValue: 1 << 2)
    public static let command = ModifierFlags(rawValue: 1 << 3)
}

/// Immutable snapshot read inside the real-time `CGEventTap` callback.
public struct GuardConfiguration: Equatable, Sendable {
    public let isEnabled: Bool
    public let lockMode: LockMode
    public let lockedDisplayID: UInt32?
    public let dockOrientation: DockOrientation
    public let guardThickness: CGFloat
    public let bypassModifier: BypassModifier
    public let isRelocating: Bool
    public let displays: [DisplayDescriptor]

    public static let minGuardThickness: CGFloat = 1.0
    public static let maxGuardThickness: CGFloat = 5.0
    public static let defaultGuardThickness: CGFloat = 2.5

    public init(
        isEnabled: Bool = true,
        lockMode: LockMode = .hybrid,
        lockedDisplayID: UInt32? = nil,
        dockOrientation: DockOrientation = .bottom,
        guardThickness: CGFloat = GuardConfiguration.defaultGuardThickness,
        bypassModifier: BypassModifier = .option,
        isRelocating: Bool = false,
        displays: [DisplayDescriptor] = []
    ) {
        self.isEnabled = isEnabled
        self.lockMode = lockMode
        self.lockedDisplayID = lockedDisplayID
        self.dockOrientation = dockOrientation
        self.guardThickness = min(max(guardThickness, Self.minGuardThickness), Self.maxGuardThickness)
        self.bypassModifier = bypassModifier
        self.isRelocating = isRelocating
        self.displays = displays
    }

    public func withRelocating(_ relocating: Bool) -> GuardConfiguration {
        GuardConfiguration(
            isEnabled: isEnabled,
            lockMode: lockMode,
            lockedDisplayID: lockedDisplayID,
            dockOrientation: dockOrientation,
            guardThickness: guardThickness,
            bypassModifier: bypassModifier,
            isRelocating: relocating,
            displays: displays
        )
    }
}
