import AppKit
import Carbon

final class AppDelegate: NSObject, NSApplicationDelegate {
    var item: NSStatusItem!
    var hotkey: EventHotKeyRef?
    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName:"headphones", accessibilityDescription:"AirPods Noise Key")
        let menu = NSMenu()
        menu.addItem(withTitle:"Toggle Noise Cancellation", action:#selector(toggle), keyEquivalent:"")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle:"Grant Accessibility…", action:#selector(permission), keyEquivalent:"")
        menu.addItem(withTitle:"Shortcut: ⌃⌥N", action:nil, keyEquivalent:"")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle:"Quit", action:#selector(NSApplication.terminate(_:)), keyEquivalent:"q")
        item.menu = menu
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _,_,context in
            guard let context = context else { return OSStatus(eventNotHandledErr) }
            Unmanaged<AppDelegate>.fromOpaque(context).takeUnretainedValue().toggle()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
        let result = RegisterEventHotKey(UInt32(kVK_ANSI_N), UInt32(controlKey | optionKey), EventHotKeyID(signature:0x414E4B59,id:1), GetApplicationEventTarget(), 0, &hotkey)
        if result != noErr { show("Shortcut unavailable; use the menu instead.") }
    }
    @objc func permission() {
        NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    @objc func toggle() {
        do { let result = try toggleActiveNoise(); playNoiseFeedback(result); show(result) }
        catch let hint as UnsupportedOutput { showOutputGuidance(hint.localizedDescription) }
        catch { show(error.localizedDescription) }
    }
    func show(_ message: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.addButton(withTitle:"OK")
        if message.hasPrefix("Noise Cancellation") {
            item.button?.toolTip = message
        } else { alert.runModal() }
    }
}
@main struct Main {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
