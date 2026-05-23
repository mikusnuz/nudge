import XCTest
@testable import Nudge

final class UserPreferencesCustomSizeTests: XCTestCase {
    private let suiteName = "NudgeLocalTests.UserPreferences"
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

    func testCustomWindowSizeRoundTrip() {
        preferences.customWindowSize = CustomWindowSize(width: 1024, height: 768)
        let stored = preferences.customWindowSize
        XCTAssertEqual(stored.width, 1024)
        XCTAssertEqual(stored.height, 768)
    }

    func testCustomSizeHotkeySetClearAndReset() {
        preferences.setCustomSizeHotkey(modifiers: 256, keyCode: 14)
        XCTAssertEqual(preferences.customSizeHotkey?.modifiers, 256)
        XCTAssertEqual(preferences.customSizeHotkey?.keyCode, 14)

        preferences.clearCustomSizeHotkey()
        XCTAssertNil(preferences.customSizeHotkey)

        preferences.setCustomSizeHotkey(modifiers: 512, keyCode: 15)
        preferences.resetCustomSizeSettings()
        XCTAssertNil(preferences.customSizeHotkey)
        XCTAssertEqual(preferences.customWindowSize.width, CustomWindowSize.defaultSize.width)
        XCTAssertEqual(preferences.customWindowSize.height, CustomWindowSize.defaultSize.height)
    }

    func testBuiltInCustomHotkeySetAndReset() {
        preferences.setCustomHotkey(for: .leftHalf, modifiers: 768, keyCode: 0)
        XCTAssertEqual(preferences.hotkey(for: .leftHalf).modifiers, 768)
        XCTAssertEqual(preferences.hotkey(for: .leftHalf).keyCode, 0)

        preferences.resetHotkey(for: .leftHalf)
        let restored = preferences.hotkey(for: .leftHalf)
        XCTAssertEqual(restored.modifiers, SnapAction.leftHalf.defaultHotkey.modifiers)
        XCTAssertEqual(restored.keyCode, SnapAction.leftHalf.defaultHotkey.keyCode)
        XCTAssertNil(preferences.customHotkey(for: .leftHalf))
    }
}
