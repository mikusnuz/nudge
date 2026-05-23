import XCTest
@testable import Nudge

final class CustomWindowSizeTests: XCTestCase {
    func testDefaultSizeIsValid() {
        XCTAssertTrue(CustomWindowSize.defaultSize.isValid)
        XCTAssertEqual(CustomWindowSize.defaultSize.width, 1280)
        XCTAssertEqual(CustomWindowSize.defaultSize.height, 800)
    }

    func testNormalizedDimensionUsesFallbackForEmptyOrInvalid() {
        XCTAssertEqual(
            CustomWindowSize.normalizedDimension("", fallback: 900, minimum: 320),
            900
        )
        XCTAssertEqual(
            CustomWindowSize.normalizedDimension("abc", fallback: 800, minimum: 320),
            800
        )
    }

    func testNormalizedDimensionEnforcesMinimum() {
        XCTAssertEqual(
            CustomWindowSize.normalizedDimension("100", fallback: 800, minimum: 320),
            320
        )
        XCTAssertEqual(
            CustomWindowSize.normalizedDimension("  640  ", fallback: 800, minimum: 240),
            640
        )
    }

    func testMinimumValidation() {
        let tooSmall = CustomWindowSize(width: 100, height: 100)
        XCTAssertFalse(tooSmall.isValid)
        let valid = CustomWindowSize(width: 320, height: 240)
        XCTAssertTrue(valid.isValid)
    }

    func testCenteredFrameClampsToVisibleArea() {
        guard let screen = NSScreen.main else { return }
        let visible = screen.visibleFrame
        let frame = CustomWindowSize.centeredFrame(
            size: CGSize(width: visible.width + 500, height: visible.height + 500),
            on: screen
        )
        XCTAssertLessThanOrEqual(frame.width, visible.width)
        XCTAssertLessThanOrEqual(frame.height, visible.height)
        XCTAssertEqual(frame.minX, visible.minX + (visible.width - frame.width) / 2, accuracy: 1)
        XCTAssertEqual(frame.minY, visible.minY + (visible.height - frame.height) / 2, accuracy: 1)
    }

    func testCenteredFrameEnforcesMinimumSize() {
        guard let screen = NSScreen.main else { return }
        let frame = CustomWindowSize.centeredFrame(size: CGSize(width: 10, height: 10), on: screen)
        XCTAssertGreaterThanOrEqual(frame.width, CustomWindowSize.minimumWidth)
        XCTAssertGreaterThanOrEqual(frame.height, CustomWindowSize.minimumHeight)
    }
}
