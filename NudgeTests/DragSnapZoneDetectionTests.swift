import XCTest
@testable import Nudge

final class DragSnapZoneDetectionTests: XCTestCase {
    let manager = DragSnapManager.shared

    func testLeftEdge() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.minX + 2, y: f.midY)), .leftHalf)
    }
    func testRightEdge() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.maxX - 2, y: f.midY)), .rightHalf)
    }
    func testTopEdge() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.midX, y: f.minY + 2)), .maximize)
    }
    func testTopLeftCorner() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.minX + 2, y: f.minY + 2)), .topLeft)
    }
    func testTopRightCorner() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.maxX - 2, y: f.minY + 2)), .topRight)
    }
    func testBottomLeftCorner() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.minX + 2, y: f.maxY - 2)), .bottomLeft)
    }
    func testBottomRightCorner() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertEqual(manager.detectSnapZone(cursor: CGPoint(x: f.maxX - 2, y: f.maxY - 2)), .bottomRight)
    }
    func testCenterOfScreen() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertNil(manager.detectSnapZone(cursor: CGPoint(x: f.midX, y: f.midY)))
    }
    func testBottomEdgeNotMapped() {
        guard let screen = NSScreen.main else { return }
        let f = screen.frame
        XCTAssertNil(manager.detectSnapZone(cursor: CGPoint(x: f.midX, y: f.maxY - 2)))
    }

    func testAppKitFramesConvertToCGAcrossVerticalDisplays() {
        let primaryMaxY: CGFloat = 1080
        let primary = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let above = CGRect(x: 0, y: 1080, width: 1920, height: 1200)
        let below = CGRect(x: 0, y: -900, width: 1600, height: 900)

        XCTAssertEqual(
            DisplayHelper.cgFrame(fromAppKitFrame: primary, primaryMaxY: primaryMaxY),
            CGRect(x: 0, y: 0, width: 1920, height: 1080)
        )
        XCTAssertEqual(
            DisplayHelper.cgFrame(fromAppKitFrame: above, primaryMaxY: primaryMaxY),
            CGRect(x: 0, y: -1200, width: 1920, height: 1200)
        )
        XCTAssertEqual(
            DisplayHelper.cgFrame(fromAppKitFrame: below, primaryMaxY: primaryMaxY),
            CGRect(x: 0, y: 1080, width: 1600, height: 900)
        )
    }

    func testCGPointConvertsToAppKitPoint() {
        XCTAssertEqual(
            DisplayHelper.appKitPoint(
                fromCGPoint: CGPoint(x: 200, y: -300),
                primaryMaxY: 1080
            ),
            CGPoint(x: 200, y: 1380)
        )
    }

    func testBestScreenSelectionUsesConvertedVerticalCoordinates() {
        let screens = [
            CGRect(x: 0, y: 0, width: 1920, height: 1080),
            CGRect(x: 0, y: 1080, width: 1920, height: 1200),
            CGRect(x: 0, y: -900, width: 1600, height: 900),
        ]

        XCTAssertEqual(
            DisplayHelper.bestScreenIndex(
                forCGWindowFrame: CGRect(x: 100, y: -1100, width: 800, height: 600),
                appKitScreenFrames: screens,
                primaryMaxY: 1080
            ),
            1
        )
        XCTAssertEqual(
            DisplayHelper.bestScreenIndex(
                forCGWindowFrame: CGRect(x: 100, y: 1200, width: 800, height: 600),
                appKitScreenFrames: screens,
                primaryMaxY: 1080
            ),
            2
        )
    }

    func testEventTapDisableEventsAreRecoverable() {
        XCTAssertTrue(DragSnapManager.isEventTapDisabled(.tapDisabledByTimeout))
        XCTAssertTrue(DragSnapManager.isEventTapDisabled(.tapDisabledByUserInput))
        XCTAssertFalse(DragSnapManager.isEventTapDisabled(.leftMouseDragged))
    }
}
