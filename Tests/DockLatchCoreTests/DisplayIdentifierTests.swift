import CoreGraphics
import DockLatchCore
import Testing

@Suite("DisplayIdentifier & SetupFingerprint")
struct DisplayIdentifierTests {

    @Test("Prefers exact UUID match over model and serial")
    func prefersExactUUIDMatchOverModelAndSerial() {
        let saved = DisplayIdentifier(uuid: "AAA-111", vendorNumber: 10, modelNumber: 20, serialNumber: 30, isBuiltIn: false, lastKnownName: "Monitor A")

        let displays = [
            DisplayDescriptor(id: 1, identifier: DisplayIdentifier(uuid: "BBB-222", vendorNumber: 10, modelNumber: 20, serialNumber: 30, isBuiltIn: false, lastKnownName: "Monitor B"), name: "Monitor B", bounds: CGRect(x: 0, y: 0, width: 1920, height: 1080), isMain: true),
            DisplayDescriptor(id: 2, identifier: DisplayIdentifier(uuid: "aaa-111", vendorNumber: 99, modelNumber: 99, serialNumber: 0, isBuiltIn: false, lastKnownName: "Monitor A"), name: "Monitor A", bounds: CGRect(x: 1920, y: 0, width: 1920, height: 1080), isMain: false)
        ]

        #expect(saved.bestMatch(in: displays)?.id == 2)
    }

    @Test("Falls back to vendor, model, and serial when UUID changes")
    func fallsBackToVendorModelSerialWhenUUIDChanges() {
        let saved = DisplayIdentifier(uuid: "OLD-UUID", vendorNumber: 100, modelNumber: 200, serialNumber: 98765, isBuiltIn: false, lastKnownName: "LG UltraFine")

        let displays = [
            DisplayDescriptor(id: 10, identifier: DisplayIdentifier(uuid: "NEW-UUID", vendorNumber: 100, modelNumber: 200, serialNumber: 98765, isBuiltIn: false, lastKnownName: "LG UltraFine"), name: "LG UltraFine", bounds: CGRect(x: 1512, y: 0, width: 2560, height: 1440), isMain: false)
        ]

        #expect(saved.bestMatch(in: displays)?.id == 10)
    }

    @Test("Returns nil when saved monitor is disconnected")
    func returnsNilWhenSavedMonitorIsDisconnected() {
        let saved = DisplayIdentifier(uuid: "EXT-UUID", vendorNumber: 55, modelNumber: 66, serialNumber: 77, isBuiltIn: false, lastKnownName: "External")
        let builtInOnly = [
            DisplayDescriptor(id: 1, identifier: DisplayIdentifier(uuid: "BUILTIN", vendorNumber: 1, modelNumber: 1, serialNumber: 0, isBuiltIn: true, lastKnownName: "Built-in"), name: "Built-in", bounds: CGRect(x: 0, y: 0, width: 1512, height: 982), isMain: true)
        ]

        #expect(saved.bestMatch(in: builtInOnly) == nil)
    }

    @Test("Setup fingerprint is order-independent and distinguishes home vs office setups")
    func setupFingerprintIsOrderIndependentAndDistinct() {
        let builtIn = DisplayDescriptor(id: 1, identifier: DisplayIdentifier(uuid: "BUILTIN", vendorNumber: 1, modelNumber: 1, serialNumber: 0, isBuiltIn: true, lastKnownName: "MacBook"), name: "MacBook", bounds: CGRect(x: 0, y: 0, width: 1512, height: 982), isMain: true)
        let homeMonitor = DisplayDescriptor(id: 2, identifier: DisplayIdentifier(uuid: "HOME-4K", vendorNumber: 2, modelNumber: 2, serialNumber: 1, isBuiltIn: false, lastKnownName: "Home 4K"), name: "Home 4K", bounds: CGRect(x: 1512, y: 0, width: 2560, height: 1440), isMain: false)
        let officeMonitor = DisplayDescriptor(id: 3, identifier: DisplayIdentifier(uuid: "OFFICE-5K", vendorNumber: 3, modelNumber: 3, serialNumber: 2, isBuiltIn: false, lastKnownName: "Office 5K"), name: "Office 5K", bounds: CGRect(x: 1512, y: 0, width: 2560, height: 1440), isMain: false)

        let homeKey1 = DisplaySetupFingerprint.key(for: [builtIn, homeMonitor])
        let homeKey2 = DisplaySetupFingerprint.key(for: [homeMonitor, builtIn])
        let officeKey = DisplaySetupFingerprint.key(for: [builtIn, officeMonitor])

        #expect(homeKey1 == homeKey2)
        #expect(homeKey1 != officeKey)
    }
}
