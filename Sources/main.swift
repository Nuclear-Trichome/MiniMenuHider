import AppKit
import Carbon.HIToolbox

// MiniMenuHider: a single, invisible-on-collapse menu-bar separator.
// No polling, accessibility permission, screen recording, or networking.
// macOS 15 target. All AppKit interactions occur on the main thread.

private enum Settings {
    static let collapsedKey = "collapsed"
    static let separatorName = "MiniMenuHider.Separator"
    static let markerWidth: CGFloat = 22
    static let shortcut = "Control + Option + Command + H"
}

private final class GlobalHotKey {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private let onPress: () -> Void

    init?(onPress: @escaping () -> Void) {
        self.onPress = onPress

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        // Carbon's registered hotkeys need no Accessibility permission.
        let handlerStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, context in
                guard let context else { return noErr }
                let instance = Unmanaged<GlobalHotKey>
                    .fromOpaque(context)
                    .takeUnretainedValue()
                instance.onPress()
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )

        guard handlerStatus == noErr else { return nil }

        let hotKeyID = EventHotKeyID(signature: OSType(0x4D484452), id: 1) // MHDR
        let modifiers = UInt32(controlKey) | UInt32(optionKey) | UInt32(cmdKey)
        let registrationStatus = RegisterEventHotKey(
            UInt32(kVK_ANSI_H),
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        guard registrationStatus == noErr else {
            if let eventHandlerRef { RemoveEventHandler(eventHandlerRef) }
            eventHandlerRef = nil
            return nil
        }
    }

    deinit {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let eventHandlerRef { RemoveEventHandler(eventHandlerRef) }
    }
}

private final class MiniMenuHider: NSObject, NSApplicationDelegate {
    private var separator: NSStatusItem?
    private var hotKey: GlobalHotKey?
    private var collapsed = UserDefaults.standard.bool(forKey: Settings.collapsedKey)

    func applicationDidFinishLaunching(_ notification: Notification) {
        // If the shortcut is already claimed, exit rather than strand icons.
        hotKey = GlobalHotKey(onPress: { [weak self] in self?.toggle() })
        guard hotKey != nil else {
            fputs("MiniMenuHider: shortcut unavailable. App not started.\n", stderr)
            NSApp.terminate(nil)
            return
        }

        let item = NSStatusBar.system.statusItem(withLength: Settings.markerWidth)
        item.autosaveName = Settings.separatorName // Persist Command-drag position.
        separator = item
        item.button?.isBordered = false
        item.button?.font = NSFont.monospacedSystemFont(ofSize: 14, weight: .medium)

        // First launch is revealed so the user can place the separator.
        showSetupMarker()
        if collapsed {
            // Allow macOS to restore saved item positions before expanding.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.applyState()
            }
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(displaysChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        NotificationCenter.default.removeObserver(self)
    }

    private func toggle() {
        collapsed.toggle()
        UserDefaults.standard.set(collapsed, forKey: Settings.collapsedKey)
        applyState()
    }

    @objc private func displaysChanged() {
        if collapsed { applyState() }
    }

    private func applyState() {
        guard let item = separator else { return }
        if collapsed {
            item.button?.title = ""
            item.button?.image = nil
            item.button?.toolTip = "MiniMenuHider: hidden. Press \(Settings.shortcut) to reveal."

            // Unlike a 10,000-point fixed spacer, use a bounded length
            // derived from the widest screen to reduce layout overhead.
            let widest = NSScreen.screens.map { $0.frame.width }.max() ?? 1512
            item.length = min(10_000, max(1_500, widest * 2))
        } else {
            showSetupMarker()
        }
    }

    private func showSetupMarker() {
        guard let item = separator else { return }
        item.length = Settings.markerWidth
        item.button?.title = "|"
        item.button?.image = nil
        item.button?.toolTip = "Place AlDente to the left of this separator. Press \(Settings.shortcut) to hide."
    }
}

let app = NSApplication.shared
private let controller = MiniMenuHider()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
