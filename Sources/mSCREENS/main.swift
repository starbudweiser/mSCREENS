import AppKit
import mSCREENSCore
import SwiftUI

/// Textes de l'appli : fichiers de langue du paquet (français, anglais, espagnol, italien ; anglais sinon).
func L(_ key: String, _ args: CVarArg...) -> String {
    let format = Language.bundle.localizedString(forKey: key, value: nil, table: nil)
    return args.isEmpty ? format : String(format: format, locale: .current, arguments: args)
}

enum Language {
    /// `MSCREENS_LANG` force une langue pour les essais.
    static let code: String = ProcessInfo.processInfo.environment["MSCREENS_LANG"]
        ?? Bundle.main.preferredLocalizations.first ?? "en"
    static let bundle: Bundle = Bundle.main.path(forResource: code, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
}

/// Essais sans fenêtre : état des écrans et des icônes (lecture seule), images des écrans de l'appli.
@MainActor
enum Headless {
    private static func wait(_ seconds: Double) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }

    /// Attend la réponse DDC de chaque écran (15 secondes au plus).
    private static func waitForScreens(_ image: ImageController) {
        for _ in 0 ..< 60 where image.screens.contains(where: { $0.link == .checking }) { wait(0.25) }
    }

    private static func describe(_ screen: ImageScreen) -> String {
        let levels = ImageSetting.allCases.map { "\($0.rawValue)=\(screen.value($0).map(String.init) ?? "—")" }
        return "\(screen.name) [\(screen.link)] \(levels.joined(separator: " ")) entrée=\(screen.values.input ?? -1) "
            + "entrées=\(screen.inputs)"
    }

    /// Essai d'écriture bref : luminosité -2 puis valeur d'origine (DDC), atténuation 20 % puis retrait (gamma).
    /// Ni l'entrée vidéo ni le volume ne sont touchés ; les réglages enregistrés sont rendus tels qu'ils étaient.
    static func imageTest() {
        Prefs.register()
        let saved = Dictionary(Displays.current().map { ("image.soft.\($0.id)", Prefs.defaults.object(forKey: "image.soft.\($0.id)")) },
                               uniquingKeysWith: { a, _ in a })
        let image = ImageController()
        image.linked = false
        image.refresh(Displays.current())
        waitForScreens(image)
        func peak(_ number: CGDirectDisplayID) -> Float {
            var count: UInt32 = 0
            var r = [CGGammaValue](repeating: 0, count: 1024), g = r, b = r
            CGGetDisplayTransferByTable(number, 1024, &r, &g, &b, &count)
            return r.prefix(Int(count)).max() ?? 0
        }
        for screen in image.screens {
            print(describe(screen))
            if screen.link == .ddc, let before = screen.value(.brightness), before >= 2 {
                image.set(.brightness, of: screen.id, to: before - 2)
                wait(1.5); image.refresh(Displays.current()); wait(3)
                let changed = image.screens.first { $0.id == screen.id }?.value(.brightness)
                image.set(.brightness, of: screen.id, to: before)
                wait(1.5); image.refresh(Displays.current()); wait(3)
                let restored = image.screens.first { $0.id == screen.id }?.value(.brightness)
                print("  DDC : \(before) → \(changed ?? -1) → \(restored ?? -1)")
            }
            let full = peak(screen.number)
            image.set(.dim, of: screen.id, to: 20)
            wait(0.6)
            let dimmed = peak(screen.number)
            image.set(.dim, of: screen.id, to: screen.values.dim)
            wait(0.6)
            print("  gamma : \(full) → \(dimmed) → \(peak(screen.number))")
        }
        image.shutDown()
        for (key, value) in saved { Prefs.defaults.set(value, forKey: key) }
    }

    static func selfTest() {
        let image = ImageController()
        image.live = false
        image.refresh(Displays.current())
        waitForScreens(image)
        for screen in image.screens { print(describe(screen)) }
        print("surveillance de la saisie :", MediaKeys.allowed)
        for d in Displays.current() {
            print("écran \(d.name) \(d.width)×\(d.height) x=\(d.x) y=\(d.y) \(d.pointsPerInch ?? 0) ppp principal=\(d.isMain)")
        }
        print("accessibilité :", MenuBarInspector.trusted)
        let icons = MenuBarInspector.icons()
        print("icônes lues : \(icons.count), décalées : \(Resync.desynced(icons).map(\.app))")
    }

    /// Photographie la vraie fenêtre (boutons compris), posée derrière les autres sans prendre le focus, puis le panneau
    /// et « À propos ». `screencapture` demande l'autorisation d'enregistrement de l'écran au processus qui lance l'essai.
    static func capture(into folder: String) {
        let model = AppModel(live: false)
        waitForScreens(model.image)
        Socle.brand("mSCREENS", color: Theme.brand)
        let main = MainWindow(model: model)
        func shoot(_ window: NSWindow, _ name: String) {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            task.arguments = ["-x", "-o", "-l", "\(window.windowNumber)", "\(folder)/\(name).png"]
            try? task.run()
            task.waitUntilExit()
        }
        for dark in [true, false] {
            NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            let suffix = dark ? "sombre" : "clair"
            for page in Page.allCases {
                model.page = page
                main.window.orderBack(nil)
                main.positionLights()
                wait(page == .menus ? 2.5 : 0.8)
                shoot(main.window, "\(page.rawValue)-\(suffix)")
            }
            let host = NSHostingView(rootView: PanelView(model: model, image: model.image, open: { _ in }, about: {}))
            let panel = NSWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize), styleMask: [.borderless],
                                 backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.contentView = host
            panel.orderBack(nil)
            wait(0.8)
            shoot(panel, "panneau-\(suffix)")
            panel.orderOut(nil)
            let about = About.makeWindow()
            about.orderBack(nil)
            wait(0.8)
            shoot(about, "a-propos-\(suffix)")
            about.orderOut(nil)
            if let screen = model.image.screens.first {
                let card = NSHostingView(rootView: IndicatorCard(screen: screen.name, setting: L("image.brightness"), value: 62))
                let window = NSWindow(contentRect: NSRect(origin: .zero, size: card.fittingSize), styleMask: [.borderless],
                                      backing: .buffered, defer: false)
                window.isOpaque = false
                window.backgroundColor = .clear
                window.contentView = card
                window.orderBack(nil)
                wait(0.6)
                shoot(window, "indicateur-\(suffix)")
                window.orderOut(nil)
            }
        }
        main.window.orderOut(nil)
    }
}

MainActor.assumeIsolated {
    let arguments = CommandLine.arguments
    if arguments.contains("--selftest") { Headless.selfTest(); exit(0) }
    if arguments.contains("--imagetest") { Headless.imageTest(); exit(0) }
    let app = NSApplication.shared
    if let index = arguments.firstIndex(of: "--capture"), index + 1 < arguments.count {
        app.setActivationPolicy(.accessory)
        Headless.capture(into: arguments[index + 1])
        exit(0)
    }
    // Une seule instance : relancer l'appli rouvre la fenêtre de celle qui tourne (utile sans aucune icône).
    if let id = Bundle.main.bundleIdentifier,
       NSRunningApplication.runningApplications(withBundleIdentifier: id).contains(where: { $0.processIdentifier != getpid() }) {
        if !arguments.contains("--agent") {
            DistributedNotificationCenter.default().postNotificationName(AppDelegate.showNotification, object: nil,
                                                                         userInfo: nil, deliverImmediately: true)
        }
        exit(0)
    }
    let delegate = AppDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
