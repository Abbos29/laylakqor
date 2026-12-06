import XCTest
@testable import Laylakqor

final class WindowCornerTests: XCTestCase {
    private let calculator = (id: CGWindowID(7), size: CGSize(width: 230, height: 408))
    private let textEdit = (id: CGWindowID(9), size: CGSize(width: 600, height: 360))

    func testEachWindowIsShapedToItsOwnCorner() {
        var corners = WindowCorners()
        let radii = corners.radii(for: [calculator, textEdit]) { ids in
            Dictionary(uniqueKeysWithValues: ids.map { ($0, $0 == 7 ? 26 : 16) })
        }
        XCTAssertEqual(radii[7], 26)
        XCTAssertEqual(radii[9], 16)
    }

    func testAWindowIsMeasuredOnceUntilItsSizeChanges() {
        var corners = WindowCorners()
        var asked: [[CGWindowID]] = []
        let measure: ([CGWindowID]) -> [CGWindowID: CGFloat] = { ids in
            asked.append(ids)
            return Dictionary(uniqueKeysWithValues: ids.map { ($0, 26) })
        }
        _ = corners.radii(for: [calculator], measure: measure)
        _ = corners.radii(for: [calculator, textEdit], measure: measure)
        _ = corners.radii(for: [calculator, textEdit], measure: measure)
        // Full screen, it loses its corners: it is measured again.
        _ = corners.radii(for: [(calculator.id, CGSize(width: 1470, height: 956)), textEdit], measure: measure)
        XCTAssertEqual(asked, [[7], [9], [7]])
    }

    func testAWindowTheServerCantMeasureHasTheUsualCorner() {
        var corners = WindowCorners()
        let radii = corners.radii(for: [calculator]) { _ in [:] }
        XCTAssertEqual(radii[7] ?? WindowCorners.usual, 18)
        XCTAssertNil(radii[7])
    }

    func testABorderlessWindowHasTheUsualCorner() {
        // The window server says 0 for a borderless window, which may well draw rounded corners of its own: square
        // snow would hang off them.
        var corners = WindowCorners()
        let radii = corners.radii(for: [calculator]) { _ in [7: 0] }
        XCTAssertNil(radii[7])
    }

    func testANonsenseRadiusIsIgnored() {
        var corners = WindowCorners()
        let radii = corners.radii(for: [calculator, textEdit]) { _ in [7: .nan, 9: 5000] }
        XCTAssertTrue(radii.isEmpty)
    }

    func testAClosedWindowIsForgotten() {
        var corners = WindowCorners()
        var asked: [[CGWindowID]] = []
        let measure: ([CGWindowID]) -> [CGWindowID: CGFloat] = { ids in
            asked.append(ids)
            return Dictionary(uniqueKeysWithValues: ids.map { ($0, 16) })
        }
        _ = corners.radii(for: [textEdit], measure: measure)
        _ = corners.radii(for: [], measure: measure)
        // A new window that happens to get the same number is measured afresh.
        _ = corners.radii(for: [textEdit], measure: measure)
        XCTAssertEqual(asked, [[9], [9]])
    }
}
