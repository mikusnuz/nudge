import XCTest
@testable import Nudge

final class HotkeyConflictTests: XCTestCase {
    func testLeftHalfDefaultConflictsWithItselfWhenNotExcluded() {
        let hotkey = SnapAction.leftHalf.defaultHotkey
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: hotkey.modifiers,
            keyCode: hotkey.keyCode
        )
        XCTAssertEqual(conflict, SnapAction.leftHalf.displayName)
    }

    func testExcludingSnapActionSkipsSelfConflict() {
        let hotkey = SnapAction.leftHalf.defaultHotkey
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: hotkey.modifiers,
            keyCode: hotkey.keyCode,
            excludingSnapAction: .leftHalf
        )
        XCTAssertNil(conflict)
    }
}
