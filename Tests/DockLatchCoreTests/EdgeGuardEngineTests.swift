import CoreGraphics
import DockLatchCore
import Testing

@Suite("EdgeGuardEngine")
struct EdgeGuardEngineTests {

    private let primary = DisplayDescriptor(
        id: 1,
        identifier: DisplayIdentifier(uuid: "A", vendorNumber: 1, modelNumber: 1, serialNumber: 1, isBuiltIn: true, lastKnownName: "Built-in"),
        name: "Built-in",
        bounds: CGRect(x: 0, y: 0, width: 1512, height: 982),
        isMain: true
    )

    private let secondary = DisplayDescriptor(
        id: 2,
        identifier: DisplayIdentifier(uuid: "B", vendorNumber: 2, modelNumber: 2, serialNumber: 2, isBuiltIn: false, lastKnownName: "Studio Display"),
        name: "Studio Display",
        bounds: CGRect(x: 1512, y: 0, width: 2560, height: 1440),
        isMain: false
    )

    @Test("Allows movement on locked display")
    func allowsMovementOnLockedDisplay() {
        let config = GuardConfiguration(
            isEnabled: true,
            lockMode: .hybrid,
            lockedDisplayID: primary.id,
            dockOrientation: .bottom,
            guardThickness: 2.5,
            bypassModifier: .option,
            displays: [primary, secondary]
        )

        #expect(EdgeGuardEngine.evaluate(location: CGPoint(x: 700, y: 981.5), deltaX: 0, deltaY: 10, activeModifiers: [], config: config) == .allow)
    }

    @Test("Clamps outward push on non-locked display bottom edge")
    func clampsOutwardPushOnNonLockedDisplayBottomEdge() {
        let config = GuardConfiguration(
            isEnabled: true,
            lockMode: .hybrid,
            lockedDisplayID: primary.id,
            dockOrientation: .bottom,
            guardThickness: 2.5,
            bypassModifier: .option,
            displays: [primary, secondary]
        )

        #expect(
            EdgeGuardEngine.evaluate(location: CGPoint(x: 2400, y: 1439.5), deltaX: 0, deltaY: 8, activeModifiers: [], config: config)
                == .clamp(location: CGPoint(x: 2400, y: 1437.5), zeroDeltaX: false, zeroDeltaY: true, needsWarp: true)
        )
    }

    @Test("Guard thickness is safely clamped to supported range")
    func guardThicknessClampsToSupportedRange() {
        let tooSmall = GuardConfiguration(guardThickness: -10)
        let tooLarge = GuardConfiguration(guardThickness: 99)
        #expect(tooSmall.guardThickness == GuardConfiguration.minGuardThickness)
        #expect(tooLarge.guardThickness == GuardConfiguration.maxGuardThickness)
    }

    @Test("Allows normal usage above guard strip on non-locked display")
    func allowsNormalUsageAboveGuardStripOnNonLockedDisplay() {
        let config = GuardConfiguration(
            isEnabled: true,
            lockMode: .hybrid,
            lockedDisplayID: primary.id,
            dockOrientation: .bottom,
            guardThickness: 2.5,
            bypassModifier: .option,
            displays: [primary, secondary]
        )

        #expect(EdgeGuardEngine.evaluate(location: CGPoint(x: 2400, y: 1430), deltaX: 3, deltaY: 5, activeModifiers: [], config: config) == .allow)
    }

    @Test("Customizable bypass modifier allows edge trigger")
    func customizableBypassModifierAllowsEdgeTrigger() {
        for (modifier, flag): (BypassModifier, ModifierFlags) in [
            (.option, .option),
            (.control, .control),
            (.shift, .shift),
            (.command, .command)
        ] {
            let config = GuardConfiguration(
                isEnabled: true,
                lockMode: .hybrid,
                lockedDisplayID: primary.id,
                dockOrientation: .bottom,
                guardThickness: 2.5,
                bypassModifier: modifier,
                displays: [primary, secondary]
            )

            #expect(EdgeGuardEngine.evaluate(location: CGPoint(x: 2400, y: 1439.5), deltaX: 0, deltaY: 12, activeModifiers: flag, config: config) == .allow)
        }
    }

    @Test("Disabled bypass never allows edge trigger")
    func disabledBypassNeverAllowsBypass() {
        let config = GuardConfiguration(
            isEnabled: true,
            lockMode: .hybrid,
            lockedDisplayID: primary.id,
            dockOrientation: .bottom,
            guardThickness: 2.5,
            bypassModifier: .none,
            displays: [primary, secondary]
        )

        #expect(
            EdgeGuardEngine.evaluate(
                location: CGPoint(x: 2400, y: 1439.5),
                deltaX: 0,
                deltaY: 12,
                activeModifiers: [.option, .control, .shift, .command],
                config: config
            ) == .clamp(location: CGPoint(x: 2400, y: 1437.5), zeroDeltaX: false, zeroDeltaY: true, needsWarp: true)
        )
    }

    @Test("Reactive-only mode and active relocation always allow")
    func reactiveOnlyAndRelocatingAlwaysAllow() {
        let reactiveConfig = GuardConfiguration(isEnabled: true, lockMode: .reactiveOnly, lockedDisplayID: primary.id, dockOrientation: .bottom, displays: [primary, secondary])
        #expect(EdgeGuardEngine.evaluate(location: CGPoint(x: 2400, y: 1439.5), deltaX: 0, deltaY: 10, activeModifiers: [], config: reactiveConfig) == .allow)

        let relocatingConfig = GuardConfiguration(isEnabled: true, lockMode: .hybrid, lockedDisplayID: primary.id, dockOrientation: .bottom, isRelocating: true, displays: [primary, secondary])
        #expect(EdgeGuardEngine.evaluate(location: CGPoint(x: 2400, y: 1439.5), deltaX: 0, deltaY: 10, activeModifiers: [], config: relocatingConfig) == .allow)
    }

    @Test("Shared boundary on vertically stacked displays is not clamped")
    func sharedBoundaryOnStackedDisplaysIsNotClamped() {
        let top = DisplayDescriptor(
            id: 2,
            identifier: DisplayIdentifier(uuid: "TOP", vendorNumber: 2, modelNumber: 2, serialNumber: 2, isBuiltIn: false, lastKnownName: "Top"),
            name: "Top",
            bounds: CGRect(x: 0, y: -1080, width: 1920, height: 1080),
            isMain: false
        )
        let config = GuardConfiguration(isEnabled: true, lockMode: .hybrid, lockedDisplayID: primary.id, dockOrientation: .bottom, guardThickness: 2.5, displays: [primary, top])

        #expect(EdgeGuardEngine.evaluate(location: CGPoint(x: 500, y: -1), deltaX: 0, deltaY: 5, activeModifiers: [], config: config) == .allow)
        #expect(
            EdgeGuardEngine.evaluate(location: CGPoint(x: 1700, y: -1), deltaX: 0, deltaY: 5, activeModifiers: [], config: config)
                == .clamp(location: CGPoint(x: 1700, y: -2.5), zeroDeltaX: false, zeroDeltaY: true, needsWarp: true)
        )
    }

    @Test("Left and right Dock orientations clamp correctly")
    func leftAndRightDockOrientationsClampCorrectly() {
        let leftConfig = GuardConfiguration(isEnabled: true, lockMode: .hybrid, lockedDisplayID: secondary.id, dockOrientation: .left, guardThickness: 2.5, displays: [primary, secondary])
        #expect(
            EdgeGuardEngine.evaluate(location: CGPoint(x: 1.0, y: 500), deltaX: -5, deltaY: 0, activeModifiers: [], config: leftConfig)
                == .clamp(location: CGPoint(x: 2.5, y: 500), zeroDeltaX: true, zeroDeltaY: false, needsWarp: true)
        )

        let rightConfig = GuardConfiguration(isEnabled: true, lockMode: .hybrid, lockedDisplayID: primary.id, dockOrientation: .right, guardThickness: 2.5, displays: [primary, secondary])
        #expect(
            EdgeGuardEngine.evaluate(location: CGPoint(x: 4071.0, y: 500), deltaX: 5, deltaY: 0, activeModifiers: [], config: rightConfig)
                == .clamp(location: CGPoint(x: 4069.5, y: 500), zeroDeltaX: true, zeroDeltaY: false, needsWarp: true)
        )
    }
}
