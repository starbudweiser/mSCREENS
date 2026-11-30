import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    static var showNotification: Notification.Name {
        Notification.Name("\(Bundle.main.bundleIdentifier ?? "mSCREENS").show")
    }

    private let model = AppModel()
    private lazy var presence = Presence(model: model)
    private var window: NSWindow?
    /// Lancement par le service ou essai : aucune fenêtre, aucun focus pris.
    private let quiet = CommandLine.arguments.contains("--agent") || ProcessInfo.processInfo.environment["MSCREENS_QUIET"] != nil

    func applicationDidFinishLaunching(_ notification: Notification) {
        Socle.brand("mSCREENS", color: Theme.brand)
        buildMainMenu()
        model.applyTheme()
        model.onIconMode = { [weak self] in
            guard let self else { return }
            presence.apply(model.iconMode)
            if window?.isVisible == true { showWindow() }
        }
        model.onOpenWindow = { [weak self] in self?.showWindow() }
        model.onCloseWindow = { [weak self] in self?.window?.performClose(nil) }
        presence.open = { [weak self] page in self?.model.page = page; self?.showWindow() }
        presence.about = { About.show() }
        presence.apply(model.iconMode)
        model.resync.statusItemScreen = { [weak self] in self?.presence.screenKey ?? "" }
        if model.resyncEnabled { model.resync.start() }
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(showFromOutside),
                                                            name: Self.showNotification, object: nil)
        let updates = UpdateEngine.shared
        updates.configure(repo: "mSCREENS", lang: { Language.code }, brandName: "mSCREENS")
        updates.autoInstall = { Prefs.defaults.bool(forKey: Prefs.autoInstall) }
        updates.canInstall = { [weak model] in model?.countdown == nil }
        if Bundle.main.bundleIdentifier?.hasSuffix(".dev") != true { updates.start() }
        if !quiet { showWindow() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        if model.countdown != nil { model.revert() }
    }

    @objc private func screensChanged() { model.screensChanged() }
    @objc private func showFromOutside() { showWindow() }
    @objc private func openSettings() { model.page = .service; showWindow() }
    @objc private func openAbout() { About.show() }

    func showWindow() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 980, height: 720),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.title = "mSCREENS"
            w.titleVisibility = .hidden
            w.titlebarAppearsTransparent = true
            w.isReleasedWhenClosed = false
            w.minSize = NSSize(width: 900, height: 620)
            w.backgroundColor = Theme.bgNS
            w.contentView = NSHostingView(rootView: MainView(model: model))
            w.delegate = self
            w.center()
            window = w
        }
        window?.present()
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        // Fermer pendant une confirmation revient à la disposition précédente.
        if model.countdown != nil { model.revert() }
        if !model.closeToIcon { NSApp.terminate(nil) }
        return true
    }

    private func buildMainMenu() {
        let bar = NSMenu()
        func submenu(_ title: String, _ items: [NSMenuItem]) {
            let holder = NSMenuItem()
            let menu = NSMenu(title: title)
            items.forEach(menu.addItem)
            holder.submenu = menu
            bar.addItem(holder)
        }
        func item(_ key: String, _ action: Selector?, _ equivalent: String = "", mine: Bool = false) -> NSMenuItem {
            let entry = NSMenuItem(title: L(key), action: action, keyEquivalent: equivalent)
            if mine { entry.target = self }
            return entry
        }
        submenu("mSCREENS", [item("about.menu", #selector(openAbout), mine: true), .separator(),
                             item("menu.settings", #selector(openSettings), ",", mine: true), .separator(),
                             item("menu.quit", #selector(NSApplication.terminate(_:)), "q")])
        submenu(L("menu.edit"), [item("menu.cut", #selector(NSText.cut(_:)), "x"), item("menu.copy", #selector(NSText.copy(_:)), "c"),
                                 item("menu.paste", #selector(NSText.paste(_:)), "v"),
                                 item("menu.selectAll", #selector(NSText.selectAll(_:)), "a")])
        submenu(L("menu.window"), [item("menu.close", #selector(NSWindow.performClose(_:)), "w"),
                                   item("menu.minimize", #selector(NSWindow.performMiniaturize(_:)), "m")])
        NSApp.mainMenu = bar
    }
}
