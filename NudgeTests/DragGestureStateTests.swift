import XCTest
@testable import Nudge

final class DragGestureStateTests: XCTestCase {
    private let windowPosition = CGPoint(x: 100, y: 100)
    private let windowSize = CGSize(width: 400, height: 300)

    func testTitleBarGeometryIncludesOnlyWindowHeader() {
        XCTAssertTrue(DragGestureState.isPointInTitleBar(
            CGPoint(x: 250, y: 120),
            windowPosition: windowPosition,
            windowSize: windowSize
        ))
        XCTAssertFalse(DragGestureState.isPointInTitleBar(
            CGPoint(x: 250, y: 141),
            windowPosition: windowPosition,
            windowSize: windowSize
        ))
        XCTAssertFalse(DragGestureState.isPointInTitleBar(
            CGPoint(x: 501, y: 120),
            windowPosition: windowPosition,
            windowSize: windowSize
        ))
    }

    func testMatchingTopmostWindowConfirmsCandidate() {
        XCTAssertTrue(DragGestureState.isWindowDragCandidate(
            point: CGPoint(x: 250, y: 120),
            windowPosition: windowPosition,
            windowSize: windowSize,
            windowPID: 100,
            topmostWindowPID: 100
        ))
    }

    func testScreenshotOverlayOwnedByAnotherProcessRejectsEntireGesture() {
        let isCandidate = DragGestureState.isWindowDragCandidate(
            point: CGPoint(x: 250, y: 120),
            windowPosition: windowPosition,
            windowSize: windowSize,
            windowPID: 100,
            topmostWindowPID: 200
        )
        var state = startedState(isCandidate: isCandidate)

        XCTAssertEqual(update(&state, cursorX: 60, windowX: 100), .ignore)
        XCTAssertEqual(update(&state, cursorX: 500, windowX: 100), .ignore)
        XCTAssertTrue(state.isActive)
        XCTAssertFalse(state.isCandidate)
    }

    func testDesktopFileDragStartingOutsideTitleBarRejectsEntireGesture() {
        let isCandidate = DragGestureState.isWindowDragCandidate(
            point: CGPoint(x: 250, y: 200),
            windowPosition: windowPosition,
            windowSize: windowSize,
            windowPID: 100,
            topmostWindowPID: 100
        )
        var state = startedState(isCandidate: isCandidate)

        XCTAssertEqual(update(&state, cursorX: 60, windowX: 100), .ignore)
        XCTAssertEqual(update(&state, cursorX: 500, windowX: 100), .ignore)
    }

    func testMissingTopmostWindowRejectsCandidate() {
        XCTAssertFalse(DragGestureState.isWindowDragCandidate(
            point: CGPoint(x: 250, y: 120),
            windowPosition: windowPosition,
            windowSize: windowSize,
            windowPID: 100,
            topmostWindowPID: nil
        ))
    }

    func testCursorMovementBelowThresholdWaits() {
        var state = startedState()

        XCTAssertEqual(update(&state, cursorX: 4, windowX: 106), .wait)
    }

    func testStationaryWindowNeverReachesSnapZoneDetection() {
        var state = startedState()

        XCTAssertEqual(update(&state, cursorX: 10, windowX: 100), .wait)
        XCTAssertEqual(update(&state, cursorX: 60, windowX: 100), .wait)
        XCTAssertEqual(update(&state, cursorX: 500, windowX: 100), .wait)
    }

    func testMinorWindowJitterNeverReachesSnapZoneDetection() {
        var state = startedState()

        XCTAssertEqual(update(&state, cursorX: 10, windowX: 103), .wait)
    }

    func testNormalWindowMovementReachesSnapZoneDetection() {
        var state = startedState()

        XCTAssertEqual(update(&state, cursorX: 10, windowX: 106), .detectSnapZone)
        XCTAssertEqual(update(&state, cursorX: 20, windowX: 110), .detectSnapZone)
    }

    func testSnappedStationaryWindowRestoresBeforeMovementGate() {
        var state = startedState()

        XCTAssertEqual(
            update(&state, cursorX: 60, windowX: 100, restoreKind: .previousFrame),
            .restore(.previousFrame)
        )
        XCTAssertEqual(update(&state, cursorX: 65, windowX: 100), .wait)
        XCTAssertEqual(update(&state, cursorX: 70, windowX: 106), .detectSnapZone)
    }

    func testMaximizedStationaryWindowRestoresBeforeMovementGate() {
        var state = startedState()

        XCTAssertEqual(
            update(&state, cursorX: 60, windowX: 100, restoreKind: .maximized),
            .restore(.maximized)
        )
    }

    func testRestoreStateIsCheckedOnlyOncePerGesture() {
        var state = startedState()
        var restoreChecks = 0

        let firstDecision = state.update(
            cursorPosition: CGPoint(x: 60, y: 0),
            currentWindowPosition: CGPoint(x: 106, y: 100)
        ) {
            restoreChecks += 1
            return nil
        }
        let secondDecision = state.update(
            cursorPosition: CGPoint(x: 70, y: 0),
            currentWindowPosition: CGPoint(x: 110, y: 100)
        ) {
            restoreChecks += 1
            return .previousFrame
        }

        XCTAssertEqual(firstDecision, .detectSnapZone)
        XCTAssertEqual(secondDecision, .detectSnapZone)
        XCTAssertEqual(restoreChecks, 1)
    }

    func testResetClearsGesture() {
        var state = startedState()

        state.reset()

        XCTAssertFalse(state.isActive)
        XCTAssertFalse(state.isCandidate)
        XCTAssertEqual(update(&state, cursorX: 60, windowX: 106), .ignore)
    }

    private func startedState(isCandidate: Bool = true) -> DragGestureState {
        var state = DragGestureState()
        state.begin(
            isCandidate: isCandidate,
            cursorPosition: CGPoint(x: 0, y: 0),
            windowPosition: windowPosition
        )
        return state
    }

    private func update(
        _ state: inout DragGestureState,
        cursorX: CGFloat,
        windowX: CGFloat,
        restoreKind: DragGestureState.RestoreKind? = nil
    ) -> DragGestureState.Decision {
        state.update(
            cursorPosition: CGPoint(x: cursorX, y: 0),
            currentWindowPosition: CGPoint(x: windowX, y: 100)
        ) {
            restoreKind
        }
    }
}
