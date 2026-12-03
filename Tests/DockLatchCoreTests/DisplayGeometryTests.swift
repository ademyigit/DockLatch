import CoreGraphics
import DockLatchCore
import Testing

@Suite("DisplayGeometry")
struct DisplayGeometryTests {

    private func makeDisplay(
        id: UInt32,
        name: String,
        rect: CGRect,
        isMain: Bool = false
    ) -> DisplayDescriptor {
        DisplayDescriptor(
            id: id,
            identifier: DisplayIdentifier(
                uuid: "UUID-\(id)",
                vendorNumber: 1,
                modelNumber: id,
                serialNumber: id * 100,
                isBuiltIn: isMain,
                lastKnownName: name
            ),
            name: name,
            bounds: rect,
            isMain: isMain
        )
    }

    @Test("Horizontal displays have full bottom edges exposed")
    func horizontalDisplaysHaveFullBottomEdgesExposed() {
        let left = makeDisplay(id: 1, name: "Built-in", rect: CGRect(x: 0, y: 0, width: 1512, height: 982), isMain: true)
        let right = makeDisplay(id: 2, name: "External", rect: CGRect(x: 1512, y: 0, width: 2560, height: 1440))

        #expect(DisplayGeometry.exposedEdgeSegments(for: left, edge: .bottom, among: [left, right]) == [0 ... 1512])
        #expect(DisplayGeometry.exposedEdgeSegments(for: right, edge: .bottom, among: [left, right]) == [1512 ... 4072])
    }

    @Test("Vertically stacked displays exclude shared bottom boundary")
    func verticallyStackedDisplaysExcludeSharedBottomBoundary() {
        let top = makeDisplay(id: 2, name: "Top 4K", rect: CGRect(x: 0, y: -1080, width: 1920, height: 1080))
        let bottom = makeDisplay(id: 1, name: "MacBook", rect: CGRect(x: 0, y: 0, width: 1512, height: 982), isMain: true)

        #expect(DisplayGeometry.exposedEdgeSegments(for: top, edge: .bottom, among: [top, bottom]) == [1512 ... 1920])
        #expect(DisplayGeometry.relocationPoint(for: top, edge: .bottom, among: [top, bottom]) == CGPoint(x: 1716, y: -1))
    }

    @Test("Completely obstructed edge returns nil relocation point")
    func completelyObstructedEdgeReturnsNilRelocationPoint() {
        let top = makeDisplay(id: 2, name: "Top Narrow", rect: CGRect(x: 200, y: -1080, width: 1000, height: 1080))
        let bottom = makeDisplay(id: 1, name: "Bottom Wide", rect: CGRect(x: 0, y: 0, width: 1920, height: 1080), isMain: true)

        #expect(DisplayGeometry.exposedEdgeSegments(for: top, edge: .bottom, among: [top, bottom]).isEmpty)
        #expect(DisplayGeometry.relocationPoint(for: top, edge: .bottom, among: [top, bottom]) == nil)
    }

    @Test("Horizontal displays exclude shared left and right edges")
    func horizontalDisplaysExcludeSharedLeftAndRightEdges() {
        let left = makeDisplay(id: 1, name: "Left", rect: CGRect(x: 0, y: 0, width: 1920, height: 1080), isMain: true)
        let right = makeDisplay(id: 2, name: "Right", rect: CGRect(x: 1920, y: 0, width: 1920, height: 1080))

        #expect(DisplayGeometry.exposedEdgeSegments(for: left, edge: .right, among: [left, right]).isEmpty)
        #expect(DisplayGeometry.exposedEdgeSegments(for: right, edge: .left, among: [left, right]).isEmpty)
        #expect(DisplayGeometry.exposedEdgeSegments(for: left, edge: .left, among: [left, right]) == [0 ... 1080])
        #expect(DisplayGeometry.exposedEdgeSegments(for: right, edge: .right, among: [left, right]) == [0 ... 1080])
    }

    @Test("displayContaining includes max edge points")
    func displayContainingIncludesMaxEdgePoints() {
        let primary = makeDisplay(id: 1, name: "Main", rect: CGRect(x: 0, y: 0, width: 1512, height: 982), isMain: true)
        let secondary = makeDisplay(id: 2, name: "External", rect: CGRect(x: 1512, y: 0, width: 2560, height: 1440))

        #expect(DisplayGeometry.displayContaining(point: CGPoint(x: 2000, y: 1440), in: [primary, secondary])?.id == 2)
    }
}
