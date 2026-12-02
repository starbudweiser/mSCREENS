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

    /// Calcul seul, sur les écrans réels, sans déplacer le curseur : d'où l'on arrive en traversant à diverses hauteurs.
    private static func routes() {
        let displays = Displays.current()
        guard let main = displays.first(where: \.isMain),
              let other = displays.first(where: { $0.x == main.maxX || $0.maxX == main.x }) else { return }
        let right = other.x == main.maxX
        let router = CursorRouter(settings: PointerSettings(align: true, slide: true), displays: displays,
                                  tops: Physical.tops(displays))
        for share in [0.02, 0.5, 0.98] {
            var go = router
            let from = CGPoint(x: Double(right ? main.maxX - 2 : main.x + 1), y: Double(main.y) + Double(main.height) * share)
            let to = go.move(from: from, dx: right ? 8 : -8, dy: 0)
            print("passage \(main.name) y=\(Int(from.y)) → \(other.name) y=\(to.map { Int($0.y) } ?? -9999)")
        }
        for share in [0.02, 0.98] {
            var back = router
            let from = CGPoint(x: Double(right ? other.x + 1 : other.maxX - 2), y: Double(other.y) + Double(other.height) * share)
            let to = back.move(from: from, dx: right ? -8 : 8, dy: 0)
            print("retour \(other.name) y=\(Int(from.y)) → \(main.name) y=\(to.map { Int($0.y) } ?? -9999)")
        }
        let bar = BarController()
        bar.displays = displays
        var done = false
        bar.scanHidden { done = true }
        for _ in 0 ..< 40 where !done { wait(0.25) }
        for report in bar.hidden {
            print("masquées sur \(report.name) : \(report.total) → \(report.apps.map { "\($0.name) \($0.count)" }.joined(separator: ", "))")
        }
        if bar.hidden.isEmpty { print("aucune icône masquée") }
        print("info-bulles candidates : \(BarController.tooltipWindows(displays).map { BarController.name($0.owner) })")
        print("touche M : \(HotKey.keyCode(for: "m") ?? 999)")
        let tap = CursorTap()
        tap.configure(settings: PointerSettings(), displays: displays, tops: [:])
        print("interception du curseur possible :", tap.start())
        tap.stop()
    }

    /// Range la première fenêtre d'une application d'essai dans des zones, l'envoie sur l'autre écran, puis la remet.
    static func windowTest(_ bundleID: String) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first,
              let window = Windows.first(of: app.processIdentifier), let start = Windows.frame(window) else {
            print("aucune fenêtre"); return
        }
        let displays = Displays.current().sorted { $0.x < $1.x }, areas = Windows.areas()
        var settings = WideSettings()
        settings.portrait = .thirds
        for display in displays {
            guard let area = areas[display.id] else { continue }
            let layout = settings.layout(for: display)
            let wanted = layout.zones(in: area).last!
            Windows.setFrame(window, wanted)
            wait(0.8)
            let got = Windows.frame(window)
            print("\(display.name) \(layout.rawValue) : voulu \(wanted) obtenu \(got ?? .zero)")
            guard let other = displays.first(where: { $0.id != display.id }), let target = areas[other.id], let got else { continue }
            let moved = Zones.transfer(got, from: area, layout: layout, to: target, layout: settings.layout(for: other))
            Windows.setFrame(window, moved)
            wait(0.8)
            print("  envoi sur \(other.name) : voulu \(moved) obtenu \(Windows.frame(window) ?? .zero)")
        }
        Windows.setFrame(window, start)
    }

    /// Essai visible avec le code de l'appli : résolution puis rotation du premier écran secondaire, chacune annulée.
    /// `rotationOnly` : la résolution n'est pas touchée.
    static func modeTest(rotationOnly: Bool) {
        let modes = ResolutionController()
        let confirm = modes.confirmRotation
        modes.confirmRotation = true
        modes.refresh(Displays.current())
        guard let screen = modes.screens.first(where: { !$0.isMain }), let before = screen.current else { return }
        func state() -> String {
            guard let s = modes.screens.first(where: { $0.id == screen.id }), let m = s.current else { return "absent" }
            let place = Displays.current().first { $0.id == screen.id }
            return "\(m.width)×\(m.height) \(Int(m.refresh.rounded())) Hz rot \(s.rotation) @\(place?.x ?? 0),\(place?.y ?? 0)"
        }
        let places = Arrangement(Displays.current())
        print("avant :", state())
        if !rotationOnly, let other = screen.rows.first(where: { $0.width == before.width * 5 / 6 && $0.height == before.height * 5 / 6 }) {
            modes.setMode(other, of: screen.id)
            wait(5); print("résolution :", state(), "compte à rebours", modes.countdown ?? -1)
            modes.revert(); wait(4); print("annulée :", state())
        }
        if screen.canRotate {
            modes.setRotation((screen.rotation + 180) % 360, of: screen.id)
            wait(6); print("rotation :", state(), "en direct", DisplayModes.orientation(screen.number) ?? -1,
                           "compte à rebours", modes.countdown ?? -1)
            // Sans réponse : le retour doit venir tout seul.
            wait(14); modes.refresh(Displays.current())
            print("après 20 s :", state(), "en direct", DisplayModes.orientation(screen.number) ?? -1)
        }
        // Quoi qu'il arrive, l'essai rend l'orientation de départ.
        if screen.canRotate, DisplayModes.orientation(screen.number) != screen.rotation {
            print("orientation non rendue par l'appli : correction")
            _ = DisplayModes.rotate(screen.number, to: screen.rotation)
            wait(4)
        }
        print("orientation finale :", DisplayModes.orientation(screen.number) ?? -1, "attendue", screen.rotation)
        Displays.apply(places, permanent: true)
        modes.confirmRotation = confirm
        print("échec :", modes.failed)
    }

    static func selfTest() {
        let image = ImageController()
        image.live = false
        image.refresh(Displays.current())
        waitForScreens(image)
        for screen in image.screens { print(describe(screen)) }
        print("surveillance de la saisie :", MediaKeys.allowed)
        let modes = ResolutionController()
        modes.live = false
        modes.refresh(Displays.current())
        for s in modes.screens { print("\(s.name) : \(s.rows.count) modes, rotation possible \(s.canRotate)") }
        routes()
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
        var scanned = false
        model.bar.scanHidden { scanned = true }
        for _ in 0 ..< 40 where !scanned { wait(0.25) }
        Socle.brand("mSCREENS", color: Theme.brand)
        let main = MainWindow(model: model)
        // La comparaison avec la maquette se fait à sa taille, même si le pointeur est sur le portrait.
        if let area = NSScreen.screens.first?.visibleFrame {
            main.window.setFrame(NSRect(origin: area.origin, size: M.window), display: false)
        }
        // MSCREENS_CAPTURE_SCALE=2 : rendu direct de la vue à 2×, pour les docs (les écrans de ce Mac sont en 1×).
        let scale = ProcessInfo.processInfo.environment["MSCREENS_CAPTURE_SCALE"].flatMap(Double.init) ?? 1
        func shoot(_ window: NSWindow, _ name: String) {
            if scale > 1, let view = window.contentView?.superview ?? window.contentView {
                let size = view.bounds.size
                guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
                rep.size = size
                guard let drawing = NSGraphicsContext(bitmapImageRep: rep) else { return }
                view.displayIgnoringOpacity(view.bounds, in: drawing)
                var png = rep
                if window.styleMask.contains(.titled), let out = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: rep.pixelsWide, pixelsHigh: rep.pixelsHigh,
                                                                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) {
                    out.size = size
                    guard let context = NSGraphicsContext(bitmapImageRep: out) else { return }
                    NSGraphicsContext.saveGraphicsState()
                    NSGraphicsContext.current = context
                    NSBezierPath(roundedRect: NSRect(origin: .zero, size: size), xRadius: 16, yRadius: 16).addClip()
                    rep.draw(in: NSRect(origin: .zero, size: size))
                    NSGraphicsContext.restoreGraphicsState()
                    png = out
                }
                try? png.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
                return
            }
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
            let host = NSHostingView(rootView: PanelView(model: model, image: model.image, wide: model.wide, bar: model.bar, open: { _ in }, about: {}))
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
            if let display = model.displays.first(where: \.isPortrait), let area = Windows.areas()[display.id] {
                let local = ZoneLayout.thirds.zones(in: CGRect(origin: .zero, size: area.size))
                let host = NSHostingView(rootView: ZonesOverlayView(zones: local, selected: 2)
                    .frame(width: area.width, height: area.height))
                let window = NSWindow(contentRect: NSRect(origin: .zero, size: area.size), styleMask: [.borderless],
                                      backing: .buffered, defer: false)
                window.isOpaque = false
                window.backgroundColor = .clear
                window.contentView = host
                window.orderBack(nil)
                wait(0.6)
                shoot(window, "zones-\(suffix)")
                window.orderOut(nil)
            }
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
    if arguments.contains("--modetest") {
        // Sans NSApplication, macOS ne rafraîchit pas l'orientation lue après une rotation.
        _ = NSApplication.shared
        Headless.modeTest(rotationOnly: arguments.contains("--rotation"))
        exit(0)
    }
    if let index = arguments.firstIndex(of: "--windowtest"), index + 1 < arguments.count {
        Headless.windowTest(arguments[index + 1]); exit(0)
    }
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
