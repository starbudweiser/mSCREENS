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

    static func capture(into folder: String) {
        let model = AppModel()
        Socle.brand("mSCREENS", color: Theme.brand)
        func save(_ view: some View, _ name: String, _ size: NSSize?, dark: Bool) {
            let host = NSHostingView(rootView: view)
            host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            let frame = NSRect(origin: .zero, size: size ?? host.fittingSize)
            let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.appearance = host.appearance
            window.contentView = host
            host.frame = frame
            host.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
            guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
            host.cacheDisplay(in: host.bounds, to: bitmap)
            let url = URL(fileURLWithPath: folder).appendingPathComponent("\(name)-\(dark ? "sombre" : "clair").png")
            try? bitmap.representation(using: .png, properties: [:])?.write(to: url)
        }
        for dark in [false, true] {
            for page in Page.allCases {
                model.page = page
                save(MainView(model: model), page.rawValue, NSSize(width: 980, height: 720), dark: dark)
            }
            save(PanelView(model: model, open: { _ in }, about: {}), "panneau", nil, dark: dark)
        }
        let about = About.makeWindow()
        if let view = about.contentView, let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
            view.cacheDisplay(in: view.bounds, to: bitmap)
            try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("a-propos.png"))
        }
    }
}

MainActor.assumeIsolated {
    let arguments = CommandLine.arguments
    if arguments.contains("--selftest") { Headless.selfTest(); exit(0) }
    let app = NSApplication.shared
    if let index = arguments.firstIndex(of: "--capture"), index + 1 < arguments.count {
        app.setActivationPolicy(.prohibited)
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
