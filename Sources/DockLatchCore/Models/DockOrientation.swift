import Foundation

/// Edge of the screen where the macOS Dock is positioned.
public enum DockOrientation: String, Codable, CaseIterable, Sendable {
    case bottom
    case left
    case right

    public init(defaultsValue: String?) {
        switch defaultsValue?.lowercased() {
        case "left":
            self = .left
        case "right":
            self = .right
        default:
            self = .bottom
        }
    }
}
