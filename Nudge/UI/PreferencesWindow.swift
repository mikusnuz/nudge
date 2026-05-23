import Cocoa
import ServiceManagement

final class PreferencesWindow: NSWindowController {
    private var tabView: NSTabView!
    private var customSizeWidthField: NSTextField!
    private var customSizeHeightField: NSTextField!
    private var customSizeRecorder: KeyRecorderView!

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 360),
            styleMask: [.titled, .closable],
            backing: .buffered, defer: false
        )
        window.title = "Nudge Local Preferences"
        window.center()
        window.isReleasedWhenClosed = false
        self.init(window: window)
        setupTabs()

        // Enable ⌘W to close
        let closeItem = NSMenuItem(title: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(closeItem)
        let fileMenuItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        fileMenuItem.submenu = fileMenu
        if NSApp.mainMenu == nil {
            NSApp.mainMenu = NSMenu()
        }
        NSApp.mainMenu?.addItem(fileMenuItem)
    }

    private func setupTabs() {
        tabView = NSTabView(frame: window!.contentView!.bounds)
        tabView.autoresizingMask = [.width, .height]

        let generalTab = NSTabViewItem(identifier: "general")
        generalTab.label = "General"
        generalTab.view = makeGeneralView()
        tabView.addTabViewItem(generalTab)

        let shortcutsTab = NSTabViewItem(identifier: "shortcuts")
        shortcutsTab.label = "Shortcuts"
        shortcutsTab.view = makeShortcutsView()
        tabView.addTabViewItem(shortcutsTab)

        let customSizeTab = NSTabViewItem(identifier: "customSize")
        customSizeTab.label = "Custom Size"
        customSizeTab.view = makeCustomSizeView()
        tabView.addTabViewItem(customSizeTab)

        window?.contentView?.addSubview(tabView)
    }

    private func makeGeneralView() -> NSView {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: 300))

        let launchCheckbox = NSButton(checkboxWithTitle: "Launch Nudge Local at login", target: self, action: #selector(toggleLaunchAtLogin(_:)))
        launchCheckbox.state = UserPreferences.shared.launchAtLogin ? .on : .off
        launchCheckbox.frame = NSRect(x: 20, y: 240, width: 300, height: 24)
        view.addSubview(launchCheckbox)

        let dragSnapCheckbox = NSButton(checkboxWithTitle: "Enable drag-snap (drag windows to screen edges)", target: self, action: #selector(toggleDragSnap(_:)))
        dragSnapCheckbox.state = UserPreferences.shared.dragSnapEnabled ? .on : .off
        dragSnapCheckbox.frame = NSRect(x: 20, y: 210, width: 400, height: 24)
        view.addSubview(dragSnapCheckbox)

        return view
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSButton) {
        let enabled = sender.state == .on
        UserPreferences.shared.launchAtLogin = enabled
        if #available(macOS 13.0, *) {
            do {
                if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch { NSLog("Failed to update login item: \(error)") }
        }
    }

    @objc private func toggleDragSnap(_ sender: NSButton) {
        UserPreferences.shared.dragSnapEnabled = sender.state == .on
        DragSnapManager.shared.reload()
    }

    private func makeShortcutsView() -> NSView {
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 480, height: 300))
        scrollView.hasVerticalScroller = true
        scrollView.autoresizingMask = [.width, .height]

        let actions = SnapAction.allCases
        let contentView = NSView(frame: NSRect(x: 0, y: 0, width: 460, height: CGFloat(actions.count) * 36 + 20))

        for (index, action) in actions.enumerated() {
            let y = contentView.frame.height - CGFloat(index + 1) * 36

            let label = NSTextField(labelWithString: action.displayName)
            label.frame = NSRect(x: 20, y: y, width: 200, height: 24)
            contentView.addSubview(label)

            let recorder = KeyRecorderView(frame: NSRect(x: 230, y: y, width: 160, height: 24))
            recorder.identifier = NSUserInterfaceItemIdentifier("recorder-\(index)")
            let hotkey = UserPreferences.shared.hotkey(for: action)
            recorder.setShortcut(modifiers: hotkey.modifiers, keyCode: hotkey.keyCode)
            recorder.conflictChecker = { modifiers, keyCode in
                HotkeyConflict.conflictDescription(
                    modifiers: modifiers,
                    keyCode: keyCode,
                    excludingSnapAction: action
                )
            }
            recorder.onRecorded = { modifiers, keyCode in
                UserPreferences.shared.setCustomHotkey(for: action, modifiers: modifiers, keyCode: keyCode)
                HotkeyManager.shared.reloadHotkeys()
            }
            recorder.onCleared = {
                UserPreferences.shared.resetHotkey(for: action)
                HotkeyManager.shared.reloadHotkeys()
                let hotkey = action.defaultHotkey
                recorder.setShortcut(modifiers: hotkey.modifiers, keyCode: hotkey.keyCode)
            }
            contentView.addSubview(recorder)

            let resetBtn = NSButton(title: "Reset", target: nil, action: nil)
            resetBtn.bezelStyle = .inline
            resetBtn.frame = NSRect(x: 400, y: y, width: 50, height: 24)
            resetBtn.tag = index
            resetBtn.target = self
            resetBtn.action = #selector(resetShortcut(_:))
            contentView.addSubview(resetBtn)
        }

        scrollView.documentView = contentView
        return scrollView
    }

    private func makeCustomSizeView() -> NSView {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: 300))
        let size = UserPreferences.shared.customWindowSize

        let description = NSTextField(wrappingLabelWithString: "Resize the focused window to this size and center it on the current display.")
        description.frame = NSRect(x: 20, y: 220, width: 440, height: 40)
        description.font = .systemFont(ofSize: 12)
        description.textColor = .secondaryLabelColor
        view.addSubview(description)

        let widthLabel = NSTextField(labelWithString: "Width:")
        widthLabel.frame = NSRect(x: 20, y: 185, width: 60, height: 24)
        view.addSubview(widthLabel)

        customSizeWidthField = NSTextField(string: String(Int(size.width)))
        customSizeWidthField.frame = NSRect(x: 90, y: 185, width: 80, height: 24)
        customSizeWidthField.delegate = self
        customSizeWidthField.target = self
        customSizeWidthField.action = #selector(customSizeFieldChanged(_:))
        view.addSubview(customSizeWidthField)

        let heightLabel = NSTextField(labelWithString: "Height:")
        heightLabel.frame = NSRect(x: 190, y: 185, width: 60, height: 24)
        view.addSubview(heightLabel)

        customSizeHeightField = NSTextField(string: String(Int(size.height)))
        customSizeHeightField.frame = NSRect(x: 260, y: 185, width: 80, height: 24)
        customSizeHeightField.delegate = self
        customSizeHeightField.target = self
        customSizeHeightField.action = #selector(customSizeFieldChanged(_:))
        view.addSubview(customSizeHeightField)

        let shortcutLabel = NSTextField(labelWithString: "Shortcut:")
        shortcutLabel.frame = NSRect(x: 20, y: 145, width: 80, height: 24)
        view.addSubview(shortcutLabel)

        customSizeRecorder = KeyRecorderView(frame: NSRect(x: 110, y: 145, width: 200, height: 24))
        customSizeRecorder.showsClearWhenEmpty = false
        if let hotkey = UserPreferences.shared.customSizeHotkey {
            customSizeRecorder.setShortcut(modifiers: hotkey.modifiers, keyCode: hotkey.keyCode)
        } else {
            customSizeRecorder.setUnassigned()
        }
        customSizeRecorder.conflictChecker = { modifiers, keyCode in
            HotkeyConflict.conflictDescription(
                modifiers: modifiers,
                keyCode: keyCode,
                excludingCustomSize: true
            )
        }
        customSizeRecorder.onRecorded = { [weak self] modifiers, keyCode in
            UserPreferences.shared.setCustomSizeHotkey(modifiers: modifiers, keyCode: keyCode)
            HotkeyManager.shared.reloadHotkeys()
            _ = self
        }
        customSizeRecorder.onCleared = { [weak self] in
            UserPreferences.shared.clearCustomSizeHotkey()
            HotkeyManager.shared.reloadHotkeys()
            self?.customSizeRecorder.setUnassigned()
        }
        view.addSubview(customSizeRecorder)

        let resetBtn = NSButton(title: "Reset", target: self, action: #selector(resetCustomSizeSettings))
        resetBtn.bezelStyle = .inline
        resetBtn.frame = NSRect(x: 320, y: 145, width: 60, height: 24)
        view.addSubview(resetBtn)

        return view
    }

    @objc private func customSizeFieldChanged(_ sender: NSTextField) {
        persistCustomSizeDimensions()
    }

    private func persistCustomSizeDimensions() {
        let current = UserPreferences.shared.customWindowSize
        let width = CustomWindowSize.normalizedDimension(
            customSizeWidthField.stringValue,
            fallback: current.width,
            minimum: CustomWindowSize.minimumWidth
        )
        let height = CustomWindowSize.normalizedDimension(
            customSizeHeightField.stringValue,
            fallback: current.height,
            minimum: CustomWindowSize.minimumHeight
        )
        customSizeWidthField.stringValue = String(Int(width))
        customSizeHeightField.stringValue = String(Int(height))
        UserPreferences.shared.customWindowSize = CustomWindowSize(width: width, height: height)
    }

    @objc private func resetCustomSizeSettings() {
        UserPreferences.shared.resetCustomSizeSettings()
        customSizeWidthField.stringValue = String(Int(CustomWindowSize.defaultSize.width))
        customSizeHeightField.stringValue = String(Int(CustomWindowSize.defaultSize.height))
        customSizeRecorder.setUnassigned()
        HotkeyManager.shared.reloadHotkeys()
    }

    @objc private func resetShortcut(_ sender: NSButton) {
        let index = sender.tag
        let action = SnapAction.allCases[index]
        UserPreferences.shared.resetHotkey(for: action)
        HotkeyManager.shared.reloadHotkeys()

        // Update only the affected KeyRecorderView, don't rebuild the whole view
        guard let scrollView = tabView.tabViewItem(at: 1).view as? NSScrollView,
              let contentView = scrollView.documentView else { return }
        let recorderID = NSUserInterfaceItemIdentifier("recorder-\(index)")
        for subview in contentView.subviews {
            if let recorder = subview as? KeyRecorderView, recorder.identifier == recorderID {
                let hotkey = action.defaultHotkey
                recorder.setShortcut(modifiers: hotkey.modifiers, keyCode: hotkey.keyCode)
                break
            }
        }
    }
}

extension PreferencesWindow: NSTextFieldDelegate {
    func controlTextDidEndEditing(_ obj: Notification) {
        guard let field = obj.object as? NSTextField,
              field === customSizeWidthField || field === customSizeHeightField else { return }
        persistCustomSizeDimensions()
    }
}
