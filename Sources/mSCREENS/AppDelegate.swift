import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static var showNotification: Notification.Name {
        Notification.Name("\(Bundle.main.bundleIdentifier ?? "mSCREENS").show")
    }

    private let model = AppModel()
    private lazy var presence = Presence(model: model)
    private var main: MainWindow?
    private var hotKey: HotKey?
    private let indicator = Indicator()
    /// Lancement par le service ou essai : aucune fenêtre, aucun focus pris.
    private let quiet = CommandLine.arguments.contains("--agent") || ProcessInfo.processInfo.environment["MSCREENS_QUIET"] != nil

    func applicationDidFinishLaunching(_ notification: Notification) {
        Socle.brand("mSCREENS", color: Theme.brand)
        SystemAccess.setUp(lang: { Language.code }, why: [L("access.why")])
        buildMainMenu()
        model.onIconMode = { [weak self] in
            guard let self else { return }
            presence.apply(model.iconMode)
            if main?.window.isVisible == true { showWindow() }
        }
        model.onOpenWindow = { [weak self] in self?.showWindow() }
        model.onCloseWindow = { [weak self] in self?.main?.window.performClose(nil) }
        presence.open = { [weak self] page in self?.model.page = page; self?.showWindow() }
        presence.about = { About.show() }
        presence.apply(model.iconMode)
        model.bar.showMenu = { [weak self] menu in self?.presence.pop(menu) }
        model.resync.statusItemScreen = { [weak self] in self?.presence.screenKey ?? "" }
        model.updateResync()
        model.image.showIndicator = { [weak self] screen, setting, value in self?.indicator.show(screen, setting, value) }
        model.startImage()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(woke),
                                                          name: NSWorkspace.didWakeNotification, object: nil)
        // ⌃⌥⎋ : suspendre ou reprendre toutes les corrections.
        hotKey = HotKey(keyCode: 53, modifiers: HotKey.controlOption) { [weak model] in model?.suspended.toggle() }
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(showFromOutside),
                                                            name: Self.showNotification, object: nil)
        let updates = UpdateEngine.shared
        updates.configure(repo: "mSCREENS", lang: { Language.code }, brandName: "mSCREENS")
        updates.autoInstall = { Prefs.defaults.bool(forKey: Prefs.autoInstall) }
        updates.canInstall = { [weak model] in
            model?.countdown == nil && model?.modes.countdown == nil && model?.image.inputCountdown == nil
        }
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
        model.modes.revert()
        model.image.shutDown()
    }

    @objc private func woke() {
        // Les écrans mettent quelques secondes à répondre après un réveil.
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak model] in MainActor.assumeIsolated { model?.woke() } }
    }
    @objc private func screensChanged() { model.screensChanged() }
    @objc private func showFromOutside() { showWindow() }
    @objc private func openSettings() { model.page = .service; showWindow() }
    @objc private func openAbout() { About.show() }

    func showWindow() {
        if main == nil {
            let window = MainWindow(model: model)
            window.shouldClose = { [weak self] in
                guard let self else { return }
                // Fermer pendant une confirmation revient à la disposition précédente.
                if model.countdown != nil { model.revert() }
                model.image.revertInput()
                model.modes.revert()
                if !model.closeToIcon { NSApp.terminate(nil) }
            }
            main = window
        }
        main?.window.present()
        main?.positionLights()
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
