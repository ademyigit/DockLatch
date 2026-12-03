import CoreGraphics
import Foundation

/// Pure multi-monitor geometry calculations in CoreGraphics global coordinates
/// (top-left origin of primary display, +Y downward).
public enum DisplayGeometry {

    /// Returns the segments along a display's Dock edge that do NOT border another display.
    public static func exposedEdgeSegments(
        for display: DisplayDescriptor,
        edge: DockOrientation,
        among displays: [DisplayDescriptor],
        adjacencyTolerance: CGFloat = 4.0
    ) -> [ClosedRange<CGFloat>] {
        let baseRange: ClosedRange<CGFloat>
        var obstructed: [ClosedRange<CGFloat>] = []

        switch edge {
        case .bottom:
            baseRange = display.bounds.minX ... display.bounds.maxX
            for other in displays where other.id != display.id {
                if abs(other.bounds.minY - display.bounds.maxY) <= adjacencyTolerance {
                    let low = max(display.bounds.minX, other.bounds.minX)
                    let high = min(display.bounds.maxX, other.bounds.maxX)
                    if high > low {
                        obstructed.append(low ... high)
                    }
                }
            }

        case .left:
            baseRange = display.bounds.minY ... display.bounds.maxY
            for other in displays where other.id != display.id {
                if abs(other.bounds.maxX - display.bounds.minX) <= adjacencyTolerance {
                    let low = max(display.bounds.minY, other.bounds.minY)
                    let high = min(display.bounds.maxY, other.bounds.maxY)
                    if high > low {
                        obstructed.append(low ... high)
                    }
                }
            }

        case .right:
            baseRange = display.bounds.minY ... display.bounds.maxY
            for other in displays where other.id != display.id {
                if abs(other.bounds.minX - display.bounds.maxX) <= adjacencyTolerance {
                    let low = max(display.bounds.minY, other.bounds.minY)
                    let high = min(display.bounds.maxY, other.bounds.maxY)
                    if high > low {
                        obstructed.append(low ... high)
                    }
                }
            }
        }

        return subtractIntervals(from: baseRange, removing: obstructed)
    }

    /// Picks a reliable point on the widest unobstructed segment of `display`'s Dock edge
    /// to trigger macOS Dock migration to `display`.
    public static func relocationPoint(
        for display: DisplayDescriptor,
        edge: DockOrientation,
        among displays: [DisplayDescriptor],
        minimumSegmentWidth: CGFloat = 8.0
    ) -> CGPoint? {
        let segments = exposedEdgeSegments(for: display, edge: edge, among: displays)
        guard let widest = segments.max(by: { ($0.upperBound - $0.lowerBound) < ($1.upperBound - $1.lowerBound) }),
              (widest.upperBound - widest.lowerBound) >= minimumSegmentWidth else {
            return nil
        }

        let mid = (widest.lowerBound + widest.upperBound) / 2.0
        switch edge {
        case .bottom:
            return CGPoint(x: mid, y: display.bounds.maxY - 1.0)
        case .left:
            return CGPoint(x: display.bounds.minX + 1.0, y: mid)
        case .right:
            return CGPoint(x: display.bounds.maxX - 1.0, y: mid)
        }
    }

    /// Finds the display containing `point`, including points resting exactly on a screen's max edge.
    public static func displayContaining(
        point: CGPoint,
        in displays: [DisplayDescriptor]
    ) -> DisplayDescriptor? {
        if let exact = displays.first(where: { $0.bounds.contains(point) }) {
            return exact
        }

        return displays.first(where: { rect in
            point.x >= rect.bounds.minX &&
            point.x <= rect.bounds.maxX &&
            point.y >= rect.bounds.minY &&
            point.y <= rect.bounds.maxY
        })
    }

    /// Subtracts a set of intervals from `base`, returning remaining non-empty sorted segments.
    public static func subtractIntervals(
        from base: ClosedRange<CGFloat>,
        removing cutouts: [ClosedRange<CGFloat>]
    ) -> [ClosedRange<CGFloat>] {
        guard !cutouts.isEmpty else { return [base] }

        let sorted = cutouts.sorted { $0.lowerBound < $1.lowerBound }
        var remaining: [ClosedRange<CGFloat>] = []
        var cursor = base.lowerBound

        for cut in sorted {
            if cut.upperBound <= cursor { continue }
            if cut.lowerBound >= base.upperBound { break }

            if cut.lowerBound > cursor {
                remaining.append(cursor ... min(cut.lowerBound, base.upperBound))
            }
            cursor = max(cursor, min(cut.upperBound, base.upperBound))
        }

        if cursor < base.upperBound {
            remaining.append(cursor ... base.upperBound)
        }

        return remaining
    }
}
