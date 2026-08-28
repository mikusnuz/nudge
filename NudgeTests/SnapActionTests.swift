import XCTest
@testable import Nudge

final class SnapActionTests: XCTestCase {
    func testAllActionsHaveDisplayNames() {
        for action in SnapAction.allCases {
            XCTAssertFalse(action.displayName.isEmpty)
        }
    }
    func testAllActionsHaveDefaultHotkeys() {
        for action in SnapAction.allCases {
            XCTAssertGreaterThan(action.defaultHotkey.modifiers, 0)
        }
    }
    func testActionCount() {
        XCTAssertEqual(SnapAction.allCases.count, 19)
    }
    func testCategoriesAreValid() {
        let valid = ["Halves", "Quarters", "Thirds", "Two Thirds", "Other", "Display"]
        for action in SnapAction.allCases {
            XCTAssertTrue(valid.contains(action.category))
        }
    }

    func testDisabledHotkeyPersistsWithoutFallingBackToDefault() {
        let suiteName = "NudgeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let preferences = UserPreferences(defaults: defaults)

        preferences.disableHotkey(for: .leftHalf)

        let hotkey = preferences.hotkey(for: .leftHalf)
        XCTAssertEqual(hotkey.modifiers, 0)
        XCTAssertEqual(hotkey.keyCode, 0)
        XCTAssertFalse(HotkeyManager.shouldRegister(modifiers: hotkey.modifiers, keyCode: hotkey.keyCode))
    }

    func testResettingDisabledHotkeyRestoresDefault() {
        let suiteName = "NudgeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let preferences = UserPreferences(defaults: defaults)

        preferences.disableHotkey(for: .rightHalf)
        preferences.resetHotkey(for: .rightHalf)

        let hotkey = preferences.hotkey(for: .rightHalf)
        XCTAssertEqual(hotkey.modifiers, SnapAction.rightHalf.defaultHotkey.modifiers)
        XCTAssertEqual(hotkey.keyCode, SnapAction.rightHalf.defaultHotkey.keyCode)
    }

    func testClearingRecorderNotifiesPersistenceLayer() {
        let recorder = KeyRecorderView(frame: NSRect(x: 0, y: 0, width: 160, height: 24))
        recorder.setShortcut(modifiers: 1, keyCode: 2)
        var recorded: (UInt32, UInt32)?
        recorder.onRecorded = { recorded = ($0, $1) }

        recorder.clearShortcut()

        XCTAssertEqual(recorder.currentModifiers, 0)
        XCTAssertEqual(recorder.currentKeyCode, 0)
        XCTAssertEqual(recorded?.0, 0)
        XCTAssertEqual(recorded?.1, 0)
    }

    func testWindowActionMirroringAndCycleDirection() {
        XCTAssertEqual(WindowManager.mirroredAction(.leftHalf), .rightHalf)
        XCTAssertEqual(WindowManager.mirroredAction(.topRight), .topLeft)
        XCTAssertEqual(WindowManager.mirroredAction(.topHalf), .bottomHalf)
        XCTAssertEqual(WindowManager.mirroredAction(.maximize), .maximize)

        XCTAssertEqual(WindowManager.cycleDirection(for: .rightThird), 1)
        XCTAssertEqual(WindowManager.cycleDirection(for: .leftTwoThirds), -1)
    }

    func testWindowFrameMatchingUsesTolerance() {
        let frame = CGRect(x: 100, y: 200, width: 800, height: 600)
        XCTAssertTrue(WindowManager.framesMatch(
            frame,
            CGRect(x: 110, y: 190, width: 810, height: 590)
        ))
        XCTAssertFalse(WindowManager.framesMatch(
            frame,
            CGRect(x: 116, y: 200, width: 800, height: 600)
        ))
    }

    func testWindowFrameHistoryKeepsOriginalAndEvictsOldest() {
        var history = WindowFrameHistory(capacity: 2)
        let original = CGRect(x: 10, y: 20, width: 300, height: 200)
        history.remember(original, for: "first")
        history.remember(CGRect(x: 0, y: 0, width: 1, height: 1), for: "first")
        history.remember(CGRect(x: 20, y: 20, width: 300, height: 200), for: "second")

        XCTAssertEqual(history.frame(for: "first"), original)

        history.remember(CGRect(x: 30, y: 20, width: 300, height: 200), for: "third")
        XCTAssertNil(history.frame(for: "first"))
        XCTAssertNotNil(history.frame(for: "second"))

        history.forget(windowID: "second")
        XCTAssertNil(history.frame(for: "second"))
    }
}
