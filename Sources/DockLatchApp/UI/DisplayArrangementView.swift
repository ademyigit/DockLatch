import DockLatchCore
import SwiftUI

/// Interactive scaled visual map of connected displays showing the current Dock
/// location and allowing one-click locking to any display.
struct DisplayArrangementView: View {
    let displays: [DisplayDescriptor]
    let lockedDisplayID: UInt32?
    let currentDockDisplayID: UInt32?
    let dockOrientation: DockOrientation
    let onSelect: (DisplayDescriptor) -> Void

    var body: some View {
        GeometryReader { proxy in
            let union = unionBounds(of: displays)
            let padding: CGFloat = 10
            let availableWidth = max(proxy.size.width - padding * 2, 1)
            let availableHeight = max(proxy.size.height - padding * 2, 1)
            let scale = min(
                availableWidth / max(union.width, 1),
                availableHeight / max(union.height, 1)
            )

            let scaledWidth = union.width * scale
            let scaledHeight = union.height * scale
            let offsetX = (proxy.size.width - scaledWidth) / 2.0
            let offsetY = (proxy.size.height - scaledHeight) / 2.0

            ZStack(alignment: .topLeading) {
                ForEach(displays) { display in
                    let rect = CGRect(
                        x: offsetX + (display.bounds.minX - union.minX) * scale,
                        y: offsetY + (display.bounds.minY - union.minY) * scale,
                        width: max(display.bounds.width * scale - 3, 28),
                        height: max(display.bounds.height * scale - 3, 22)
                    )
                    let isLocked = display.id == lockedDisplayID
                    let hasDock = display.id == currentDockDisplayID

                    Button {
                        onSelect(display)
                    } label: {
                        displayTile(display: display, isLocked: isLocked, hasDock: hasDock)
                            .frame(width: rect.width, height: rect.height)
                    }
                    .buttonStyle(.plain)
                    .position(x: rect.midX, y: rect.midY)
                    .help("\(display.name) (\(display.resolutionLabel))")
                }
            }
        }
        .frame(height: 112)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func displayTile(display: DisplayDescriptor, isLocked: Bool, hasDock: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(isLocked ? Color.accentColor.opacity(0.22) : Color(nsColor: .controlBackgroundColor))

            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(
                    isLocked ? Color.accentColor : Color.primary.opacity(0.22),
                    lineWidth: isLocked ? 2 : 1
                )

            VStack(spacing: 2) {
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
                Text(display.name)
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.horizontal, 4)
            }

            if hasDock {
                miniDockIndicator
            }
        }
    }

    @ViewBuilder
    private var miniDockIndicator: some View {
        switch dockOrientation {
        case .bottom:
            VStack {
                Spacer()
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: 24, height: 3.5)
                    .padding(.bottom, 3)
            }
        case .left:
            HStack {
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: 3.5, height: 22)
                    .padding(.leading, 3)
                Spacer()
            }
        case .right:
            HStack {
                Spacer()
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: 3.5, height: 22)
                    .padding(.trailing, 3)
            }
        }
    }

    private func unionBounds(of displays: [DisplayDescriptor]) -> CGRect {
        guard let first = displays.first else {
            return CGRect(x: 0, y: 0, width: 100, height: 100)
        }
        return displays.dropFirst().reduce(first.bounds) { $0.union($1.bounds) }
    }
}
