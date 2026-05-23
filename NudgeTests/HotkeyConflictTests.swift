import XCTest
@testable import Nudge

final class HotkeyConflictTests: XCTestCase {
    private let suiteName = "NudgeLocalTests.HotkeyConflict"
    private var defaults: UserDefaults!
    private var preferences: UserPreferences!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = UserPreferences(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testLeftHalfDefaultConflictsWithItselfWhenNotExcluded() {
        let hotkey = SnapAction.leftHalf.defaultHotkey
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: hotkey.modifiers,
            keyCode: hotkey.keyCode,
            preferences: preferences
        )
        XCTAssertEqual(conflict, SnapAction.leftHalf.displayName)
    }

    func testExcludingSnapActionSkipsSelfConflict() {
        let hotkey = SnapAction.leftHalf.defaultHotkey
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: hotkey.modifiers,
            keyCode: hotkey.keyCode,
            preferences: preferences,
            excludingSnapAction: .leftHalf
        )
        XCTAssertNil(conflict)
    }

    func testCustomSizeHotkeyConflictsWithSnapAction() {
        let snapHotkey = SnapAction.rightHalf.defaultHotkey
        preferences.setCustomSizeHotkey(modifiers: snapHotkey.modifiers, keyCode: snapHotkey.keyCode)
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: snapHotkey.modifiers,
            keyCode: snapHotkey.keyCode,
            preferences: preferences,
            excludingCustomSize: true
        )
        XCTAssertEqual(conflict, SnapAction.rightHalf.displayName)
    }

    func testConflictUsesInjectedPreferencesNotShared() {
        preferences.setCustomHotkey(for: .leftHalf, modifiers: 111, keyCode: 222)
        let conflict = HotkeyConflict.conflictDescription(
            modifiers: 111,
            keyCode: 222,
            preferences: preferences
        )
        XCTAssertEqual(conflict, SnapAction.leftHalf.displayName)
        XCTAssertNil(UserPreferences.shared.customHotkey(for: .leftHalf))
    }
}
