import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var panel: CompanionPanel?
    private var characterIndex = Companion.all.firstIndex {
        $0.sheet == UserDefaults.standard.string(forKey: "character")
    } ?? 0
    private var sizeIndex = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let screen = NSScreen.main else { return }
        let sheet = SpriteSheet(Companion.all[characterIndex])
        statusItem.button?.image = sheet.portrait
        statusItem.button?.toolTip = "Murdonna"
        statusItem.button?.setAccessibilityLabel("Murdonna")
        updateMenu()
        panel = CompanionPanel(sheet: sheet, preset: SizePreset.all[sizeIndex], screen: screen)
        panel?.orderFrontRegardless()
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        panel?.updateLayout()
    }

    private func updateMenu() {
        let menu = NSMenu()
        menu.addItem(options(String(localized: "menu.character"), names: Companion.all.map(\.name),
                             selected: characterIndex, action: #selector(selectCharacter)))
        menu.addItem(options(String(localized: "menu.size"), names: SizePreset.all.map(\.name),
                             selected: sizeIndex, action: #selector(selectSize)))
        menu.addItem(.separator())
        menu.addItem(withTitle: String(localized: "menu.quit"), action: #selector(NSApp.terminate(_:)),
                     keyEquivalent: "q")
        statusItem.menu = menu
    }

    private func options(_ title: String, names: [String], selected: Int, action: Selector) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: title)
        for (index, name) in names.enumerated() {
            let item = submenu.addItem(withTitle: name, action: action, keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = index == selected ? .on : .off
        }
        parent.submenu = submenu
        return parent
    }

    @objc private func selectCharacter(_ item: NSMenuItem) {
        guard characterIndex != item.tag else { return }
        characterIndex = item.tag
        let companion = Companion.all[characterIndex]
        let sheet = SpriteSheet(companion)
        UserDefaults.standard.set(companion.sheet, forKey: "character")
        panel?.changeCharacter(to: sheet)
        statusItem.button?.image = sheet.portrait
        updateMenu()
    }

    @objc private func selectSize(_ item: NSMenuItem) {
        sizeIndex = item.tag
        panel?.resize(to: SizePreset.all[sizeIndex])
        updateMenu()
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.run()
