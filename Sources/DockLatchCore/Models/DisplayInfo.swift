import CoreGraphics
import Foundation

/// Stable hardware fingerprint used to remember a user's locked display
/// across sleep/wake cycles, dock reconnections, and CGDirectDisplayID changes.
public struct DisplayIdentifier: Codable, Hashable, Sendable {
    public let uuid: String?
    public let vendorNumber: UInt32
    public let modelNumber: UInt32
    public let serialNumber: UInt32
    public let isBuiltIn: Bool
    public let lastKnownName: String

    public init(
        uuid: String?,
        vendorNumber: UInt32,
        modelNumber: UInt32,
        serialNumber: UInt32,
        isBuiltIn: Bool,
        lastKnownName: String
    ) {
        self.uuid = uuid?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        self.vendorNumber = vendorNumber
        self.modelNumber = modelNumber
        self.serialNumber = serialNumber
        self.isBuiltIn = isBuiltIn
        self.lastKnownName = lastKnownName
    }

    /// Stable canonical token used to fingerprint multi-monitor setups (e.g., Home vs Office).
    public var profileToken: String {
        if let uuid = uuid?.lowercased() {
            return "uuid:\(uuid)"
        }
        return "hw:\(vendorNumber)-\(modelNumber)-\(serialNumber)-\(isBuiltIn ? 1 : 0)"
    }

    /// Finds the best matching currently connected display for this saved fingerprint.
    public func bestMatch(in displays: [DisplayDescriptor]) -> DisplayDescriptor? {
        if let savedUUID = uuid?.lowercased() {
            if let exact = displays.first(where: { $0.identifier.uuid?.lowercased() == savedUUID }) {
                return exact
            }
        }

        if serialNumber != 0 {
            if let serialMatch = displays.first(where: {
                $0.identifier.vendorNumber == vendorNumber &&
                $0.identifier.modelNumber == modelNumber &&
                $0.identifier.serialNumber == serialNumber
            }) {
                return serialMatch
            }
        }

        if let modelMatch = displays.first(where: {
            $0.identifier.vendorNumber == vendorNumber &&
            $0.identifier.modelNumber == modelNumber &&
            $0.identifier.isBuiltIn == isBuiltIn
        }) {
            return modelMatch
        }

        return nil
    }
}

/// Snapshot of a connected macOS display in CoreGraphics global coordinates
/// (origin at top-left of the primary display, +Y pointing downward).
public struct DisplayDescriptor: Equatable, Identifiable, Sendable {
    public let id: UInt32
    public let identifier: DisplayIdentifier
    public let name: String
    public let bounds: CGRect
    public let isMain: Bool

    public init(
        id: UInt32,
        identifier: DisplayIdentifier,
        name: String,
        bounds: CGRect,
        isMain: Bool
    ) {
        self.id = id
        self.identifier = identifier
        self.name = name
        self.bounds = bounds
        self.isMain = isMain
    }

    public var resolutionLabel: String {
        "\(Int(bounds.width.rounded()))×\(Int(bounds.height.rounded()))"
    }
}

/// Computes a stable key representing a specific set of connected monitors
/// (e.g., laptop + home monitor vs laptop + two office monitors).
public enum DisplaySetupFingerprint {
    public static func key(for displays: [DisplayDescriptor]) -> String {
        displays
            .map(\.identifier.profileToken)
            .sorted()
            .joined(separator: "|")
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
