import XCTest
@testable import Nudge

final class UserPreferencesCustomSizeTests: XCTestCase {
    private let suiteName = "NudgeLocalTests"
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testCustomSizePersistenceRoundTrip() throws {
        let encoded = try JSONEncoder().encode(CustomWindowSize(width: 1024, height: 768))
        defaults.set(encoded, forKey: "customWindowSize")
        let data = try XCTUnwrap(defaults.data(forKey: "customWindowSize"))
        let decoded = try JSONDecoder().decode(CustomWindowSize.self, from: data)
        XCTAssertEqual(decoded.width, 1024)
        XCTAssertEqual(decoded.height, 768)
    }

    func testCustomSizeHotkeyClearing() {
        defaults.set(["modifiers": UInt32(1), "keyCode": UInt32(2)], forKey: "customSizeHotkey")
        defaults.removeObject(forKey: "customSizeHotkey")
        XCTAssertNil(defaults.dictionary(forKey: "customSizeHotkey"))
    }
}
