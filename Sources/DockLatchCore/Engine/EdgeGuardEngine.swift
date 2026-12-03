import CoreGraphics
import Foundation

/// Outcome produced by `EdgeGuardEngine` for a single pointer event.
public enum GuardDecision: Equatable, Sendable {
    /// Pass the event through unmodified.
    case allow
    /// Clamp the pointer just inside the safe area and suppress outward push delta.
    case clamp(location: CGPoint, zeroDeltaX: Bool, zeroDeltaY: Bool, needsWarp: Bool)
}

/// Pure, deterministic edge-guard evaluator designed to run inside a real-time `CGEventTap`.
public enum EdgeGuardEngine {

    public static func evaluate(
        location: CGPoint,
        deltaX: Double,
        deltaY: Double,
        activeModifiers: ModifierFlags,
        config: GuardConfiguration
    ) -> GuardDecision {
        guard config.isEnabled,
              config.lockMode == .hybrid,
              !config.isRelocating,
              config.displays.count > 1,
              let lockedDisplayID = config.lockedDisplayID else {
            return .allow
        }

        if config.bypassModifier.isActive(in: activeModifiers) {
            return .allow
        }

        guard let display = DisplayGeometry.displayContaining(point: location, in: config.displays) else {
            return .allow
        }

        if display.id == lockedDisplayID {
            return .allow
        }

        let exposedSegments = DisplayGeometry.exposedEdgeSegments(
            for: display,
            edge: config.dockOrientation,
            among: config.displays
        )
        guard !exposedSegments.isEmpty else {
            return .allow
        }

        let thickness = config.guardThickness

        switch config.dockOrientation {
        case .bottom:
            let thresholdY = display.bounds.maxY - thickness
            guard location.y >= thresholdY,
                  exposedSegments.contains(where: { $0.contains(location.x) }) else {
                return .allow
            }
            let breached = location.y > thresholdY
            let pushingOutward = deltaY > 0
            guard breached || pushingOutward else {
                return .allow
            }
            return .clamp(
                location: CGPoint(x: location.x, y: thresholdY),
                zeroDeltaX: false,
                zeroDeltaY: pushingOutward,
                needsWarp: breached
            )

        case .left:
            let thresholdX = display.bounds.minX + thickness
            guard location.x <= thresholdX,
                  exposedSegments.contains(where: { $0.contains(location.y) }) else {
                return .allow
            }
            let breached = location.x < thresholdX
            let pushingOutward = deltaX < 0
            guard breached || pushingOutward else {
                return .allow
            }
            return .clamp(
                location: CGPoint(x: thresholdX, y: location.y),
                zeroDeltaX: pushingOutward,
                zeroDeltaY: false,
                needsWarp: breached
            )

        case .right:
            let thresholdX = display.bounds.maxX - thickness
            guard location.x >= thresholdX,
                  exposedSegments.contains(where: { $0.contains(location.y) }) else {
                return .allow
            }
            let breached = location.x > thresholdX
            let pushingOutward = deltaX > 0
            guard breached || pushingOutward else {
                return .allow
            }
            return .clamp(
                location: CGPoint(x: thresholdX, y: location.y),
                zeroDeltaX: pushingOutward,
                zeroDeltaY: false,
                needsWarp: breached
            )
        }
    }
}
