import Foundation

enum HotkeyConflict {
    /// Returns a human-readable label for the conflicting binding, if any.
    static func conflictDescription(
        modifiers: UInt32,
        keyCode: UInt32,
        preferences: UserPreferences = .shared,
        excludingSnapAction: SnapAction? = nil,
        excludingCustomSize: Bool = false
    ) -> String? {
        for action in SnapAction.allCases {
            if action == excludingSnapAction { continue }
            let existing = preferences.hotkey(for: action)
            if existing.modifiers == modifiers && existing.keyCode == keyCode {
                return action.displayName
            }
        }
        if !excludingCustomSize,
           let custom = preferences.customSizeHotkey,
           custom.modifiers == modifiers,
           custom.keyCode == keyCode {
            return "Custom Size"
        }
        return nil
    }
}
