import Cocoa
import Carbon
import ServiceManagement

final class StatusBarController: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var preferencesWindow: PreferencesWindow?
    private var lastFrontAppName: String = ""
    private var lastFrontAppBundleID: String = ""

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            if let icon = NSImage(named: "MenuBarIcon") {
                icon.isTemplate = true
                button.image = icon
            } else {
                button.image = makeGridImage()
            }
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appDidActivate(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil
        )
    }

    @objc private func appDidActivate(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let bundleID = app.bundleIdentifier,
              bundleID != "se.local.NudgeLocal" else { return }
        lastFrontAppName = app.localizedName ?? "App"
        lastFrontAppBundleID = bundleID
    }

    func menuWillOpen(_ menu: NSMenu) {
        menu.removeAllItems()
        buildMenu(menu)
    }

    private func buildMenu(_ menu: NSMenu) {
        // Halves
        addSnapItem(menu, .leftHalf)
        addSnapItem(menu, .rightHalf)
        addSnapItem(menu, .topHalf)
        addSnapItem(menu, .bottomHalf)
        menu.addItem(.separator())

        // Quarters
        addSnapItem(menu, .topLeft)
        addSnapItem(menu, .topRight)
        addSnapItem(menu, .bottomLeft)
        addSnapItem(menu, .bottomRight)
        menu.addItem(.separator())

        // Thirds
        addSnapItem(menu, .leftThird)
        addSnapItem(menu, .centerThird)
        addSnapItem(menu, .rightThird)
        menu.addItem(.separator())

        // Two Thirds
        addSnapItem(menu, .leftTwoThirds)
        addSnapItem(menu, .centerTwoThirds)
        addSnapItem(menu, .rightTwoThirds)
        menu.addItem(.separator())

        // Display
        addSnapItem(menu, .nextDisplay)
        addSnapItem(menu, .previousDisplay)
        menu.addItem(.separator())

        // Maximize / Center / Restore / Custom Size
        addSnapItem(menu, .maximize)
        addSnapItem(menu, .center)
        addSnapItem(menu, .restore)
        addCustomSizeItem(menu)
        menu.addItem(.separator())

        // Accessibility permission
        if !AccessibilityHelper.shared.isAccessibilityGranted {
            let permItem = NSMenuItem(title: "⚠ Grant Accessibility Permission", action: #selector(openAccessibilitySettings), keyEquivalent: "")
            permItem.target = self
            menu.addItem(permItem)
            menu.addItem(.separator())
        }

        // Settings
        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openPreferences), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        menu.addItem(.separator())

        // Ignore
        let appName = lastFrontAppName
        let bundleID = lastFrontAppBundleID
        if !bundleID.isEmpty {
            let isIgnored = UserPreferences.shared.isAppIgnored(bundleID)
            let ignoreTitle = isIgnored ? "Stop Ignoring \"\(appName)\"" : "Ignore \"\(appName)\""
            let ignoreItem = NSMenuItem(title: ignoreTitle, action: #selector(toggleIgnoreApp(_:)), keyEquivalent: "")
            ignoreItem.target = self
            ignoreItem.representedObject = bundleID
            menu.addItem(ignoreItem)
            menu.addItem(.separator())
        }

        // About / Quit
        let aboutItem = NSMenuItem(title: "About Nudge Local", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)
        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    private func addCustomSizeItem(_ menu: NSMenu) {
        let title = "Apply Custom Size"
        let item = NSMenuItem()
        item.target = self
        item.action = #selector(applyCustomSizeClicked)
        if let hotkey = UserPreferences.shared.customSizeHotkey {
            let shortcutText = shortcutDescription(modifiers: hotkey.modifiers, keyCode: hotkey.keyCode)
            let attrStr = NSMutableAttributedString(string: title, attributes: [
                .font: NSFont.systemFont(ofSize: 14)
            ])
            let shortcut = NSAttributedString(string: "  \(shortcutText)", attributes: [
                .font: NSFont.systemFont(ofSize: 12, weight: .regular),
                .foregroundColor: NSColor.secondaryLabelColor
            ])
            attrStr.append(shortcut)
            item.attributedTitle = attrStr
        } else {
            item.title = title
        }
        menu.addItem(item)
    }

    @objc private func applyCustomSizeClicked() {
        WindowManager.shared.applyCustomSize()
    }

    private func addSnapItem(_ menu: NSMenu, _ action: SnapAction) {
        let hotkey = UserPreferences.shared.hotkey(for: action)
        let shortcutText = shortcutDescription(modifiers: hotkey.modifiers, keyCode: hotkey.keyCode)

        // Use attributed title: "Left Half" left-aligned, shortcut right
        let title = action.displayName
        let fullTitle = "\(title)        \(shortcutText)"

        let item = NSMenuItem()
        item.target = self
        item.action = #selector(menuActionClicked(_:))
        item.representedObject = action
        item.image = SnapIconGenerator.icon(for: action)

        // Create attributed string with monospaced shortcut
        let attrStr = NSMutableAttributedString(string: title, attributes: [
            .font: NSFont.systemFont(ofSize: 14)
        ])
        let shortcut = NSAttributedString(string: "  \(shortcutText)", attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: NSColor.secondaryLabelColor
        ])
        attrStr.append(shortcut)
        item.attributedTitle = attrStr

        menu.addItem(item)
    }

    // MARK: - Actions

    @objc private func menuActionClicked(_ sender: NSMenuItem) {
        guard let action = sender.representedObject as? SnapAction else { return }
        WindowManager.shared.performAction(action)
    }

    @objc private func toggleIgnoreApp(_ sender: NSMenuItem) {
        guard let bundleID = sender.representedObject as? String else { return }
        if UserPreferences.shared.isAppIgnored(bundleID) {
            UserPreferences.shared.removeIgnoredApp(bundleID)
        } else {
            UserPreferences.shared.addIgnoredApp(bundleID)
        }
    }

    @objc private func openPreferences() {
        if preferencesWindow == nil {
            preferencesWindow = PreferencesWindow()
        }
        preferencesWindow?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func openAccessibilitySettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Nudge Local"
        alert.informativeText = "Local privacy-hardened build of Nudge."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    // MARK: - Helpers

    private func shortcutDescription(modifiers: UInt32, keyCode: UInt32) -> String {
        var parts: [String] = []
        if modifiers & UInt32(controlKey) != 0 { parts.append("⌃") }
        if modifiers & UInt32(optionKey) != 0 { parts.append("⌥") }
        if modifiers & UInt32(cmdKey) != 0 { parts.append("⌘") }
        if modifiers & UInt32(shiftKey) != 0 { parts.append("⇧") }
        parts.append(keyCodeToString(keyCode))
        return parts.joined(separator: " ")
    }

    private func keyCodeToString(_ keyCode: UInt32) -> String {
        switch Int(keyCode) {
        case kVK_LeftArrow: return "←"
        case kVK_RightArrow: return "→"
        case kVK_UpArrow: return "↑"
        case kVK_DownArrow: return "↓"
        case kVK_Return: return "Return"
        case kVK_Delete: return "Backspace"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_C: return "C"
        default: return "?"
        }
    }

    private func makeGridImage() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18))
        image.lockFocus()
        NSColor.controlTextColor.set()
        NSBezierPath(rect: NSRect(x: 1, y: 1, width: 7, height: 7)).fill()
        NSBezierPath(rect: NSRect(x: 10, y: 1, width: 7, height: 7)).fill()
        NSBezierPath(rect: NSRect(x: 1, y: 10, width: 7, height: 7)).fill()
        NSBezierPath(rect: NSRect(x: 10, y: 10, width: 7, height: 7)).fill()
        image.unlockFocus()
        image.isTemplate = true
        return image
    }
}
