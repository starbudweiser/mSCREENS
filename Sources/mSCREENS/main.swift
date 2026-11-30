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
    static func selfTest() {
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
        let model = AppModel()
        Socle.brand("mSCREENS", color: Theme.brand)
        let main = MainWindow(model: model)
        func wait(_ seconds: Double) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }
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
            let host = NSHostingView(rootView: PanelView(model: model, open: { _ in }, about: {}))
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
        }
        main.window.orderOut(nil)
    }
}

MainActor.assumeIsolated {
    let arguments = CommandLine.arguments
    if arguments.contains("--selftest") { Headless.selfTest(); exit(0) }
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
