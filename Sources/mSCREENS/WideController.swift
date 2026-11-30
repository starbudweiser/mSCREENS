import AppKit
import mSCREENSCore

/// « Large + Portrait » : passage du curseur, zones à l'écran, envoi sur l'autre écran, règles à l'ouverture.
@MainActor
final class WideController: ObservableObject {
    /// Interrupteur général (« Corrections large + portrait » du panneau).
    @Published var enabled = true { didSet { Prefs.defaults.set(enabled, forKey: "wide.enabled"); update() } }
    @Published var settings = WideSettings() {
        didSet { Prefs.defaults.set(try? JSONEncoder().encode(settings), forKey: "wide.settings"); update() }
    }
    @Published var send = false { didSet { Prefs.defaults.set(send, forKey: "wide.send"); update() } }
    @Published var rules: [AppRule] = [] { didSet { Prefs.defaults.set(try? JSONEncoder().encode(rules), forKey: "wide.rules") } }
    @Published private(set) var displays: [DisplayInfo] = []
    /// Haut de chaque écran sur le bureau, en millimètres sous le haut de l'écran principal.
    @Published private(set) var tops: [String: Double] = [:]

    var suspended = false { didSet { if suspended != oldValue { update() } } }
    /// Verrou du Dock, indépendant de l'interrupteur « large + portrait » ; il partage l'interception du curseur.
    var dock = DockLockSettings() { didSet { update() } }
    /// Faux pour les essais sans fenêtre : aucune interception ni déplacement.
    var live = true
    private var started = false
    private let cursor = CursorTap()
    private let overlay = SnapOverlay()
    private var monitor: Any?
    private var hotKey: HotKey?
    private var observer: NSObjectProtocol?
    private var retry: Timer?
    /// Les règles se taisent quelques secondes après un changement d'écrans, le temps que mDESK replace ses fenêtres.
    private var quietUntil = Date.distantPast
    private var drag: (window: AXUIElement, start: CGRect, shown: Bool)?

    var active: Bool { enabled && !suspended }

    init() {
        let defaults = Prefs.defaults
        defaults.register(defaults: ["wide.enabled": true])
        enabled = defaults.bool(forKey: "wide.enabled")
        send = defaults.bool(forKey: "wide.send")
        if let data = defaults.data(forKey: "wide.settings"), let saved = try? JSONDecoder().decode(WideSettings.self, from: data) {
            settings = saved
        }
        if let data = defaults.data(forKey: "wide.rules"), let saved = try? JSONDecoder().decode([AppRule].self, from: data) {
            rules = saved
        }
    }

    func start() {
        started = true
        observer = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didLaunchApplicationNotification,
                                                                     object: nil, queue: .main) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard let id = app?.bundleIdentifier, let pid = app?.processIdentifier else { return }
            MainActor.assumeIsolated { self?.launched(id, pid) }
        }
        // L'autorisation peut être accordée plus tard : l'interception est retentée sans relancer l'appli.
        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.startCursor() } }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        retry = timer
        update()
    }

    func screensChanged(_ displays: [DisplayInfo]) {
        if Set(displays.map(\.id)) != Set(self.displays.map(\.id)) || displays != self.displays {
            quietUntil = Date().addingTimeInterval(10)
        }
        self.displays = displays
        tops = Physical.tops(displays, saved: savedTops)
        update()
    }

    func woke() { quietUntil = Date().addingTimeInterval(10) }

    // MARK: Hauteurs réelles

    private var topsKey: String { "wide.tops.\(displays.first(where: \.isMain)?.id ?? "")" }
    private var savedTops: [String: Double] { Prefs.defaults.dictionary(forKey: topsKey) as? [String: Double] ?? [:] }

    func setTop(_ id: String, _ millimetres: Double) {
        tops[id] = millimetres
        var saved = savedTops
        saved[id] = millimetres
        if live { Prefs.defaults.set(saved, forKey: topsKey) }
        update()
    }

    // MARK: Mise en route

    private func update() {
        guard started, live else { return }
        cursor.configure(settings: active ? settings.pointer : PointerSettings(), displays: displays, tops: tops, dock: dockGuard)
        startCursor()
        if active && settings.snap {
            if monitor == nil {
                monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .flagsChanged]) {
                    [weak self] event in
                    let type = event.type, shift = event.modifierFlags.contains(.shift)
                    MainActor.assumeIsolated { self?.mouse(type, shift: shift) }
                }
            }
        } else if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
            drag = nil
            overlay.hide()
        }
        if active && send {
            if hotKey == nil { hotKey = HotKey(keyCode: 124, modifiers: HotKey.controlOption) { [weak self] in self?.sendToNext() } }
        } else {
            hotKey?.unregister()
            hotKey = nil
        }
    }

    private func startCursor() {
        guard started, live else { return }
        let sideBySide = displays.contains { a in displays.contains { a.maxX == $0.x } }
        if (active && settings.pointer.isActive && sideBySide) || dockGuard != nil { cursor.start() } else { cursor.stop() }
    }

    private var dockGuard: DockGuard? {
        guard dock.locked, !suspended, displays.count > 1, let main = displays.first(where: \.isMain) else { return nil }
        let side = CFPreferencesCopyAppValue("orientation" as CFString, "com.apple.dock" as CFString) as? String
        return DockGuard(keep: main.id, edge: DockEdge(rawValue: side ?? "") ?? .bottom, allowOption: dock.allowOption)
    }

    // MARK: Glisser avec ⇧

    private func mouse(_ type: NSEvent.EventType, shift: Bool) {
        switch type {
        case .leftMouseDown:
            drag = nil
            overlay.hide()
        case .leftMouseDragged, .flagsChanged:
            guard NSEvent.pressedMouseButtons & 1 != 0 else { return }
            guard shift else { drag?.shown = false; overlay.hide(); return }
            if drag == nil {
                guard let window = Windows.under(Windows.pointer), let frame = Windows.frame(window) else { return }
                drag = (window, frame, false)
                return
            }
            // Seul un déplacement de la fenêtre montre les zones : glisser du texte ou un fichier ne fait rien.
            guard var current = drag else { return }
            if !current.shown {
                guard let frame = Windows.frame(current.window), frame.origin != current.start.origin,
                      frame.size == current.start.size else { return }
            }
            guard let (display, area) = screenUnderPointer() else { overlay.hide(); return }
            let layout = settings.layout(for: display)
            overlay.show(layout.zones(in: area), in: area, selected: layout.index(at: Windows.pointer, in: area))
            current.shown = true
            drag = current
        case .leftMouseUp:
            defer { drag = nil; overlay.hide() }
            guard shift, let current = drag, current.shown, let (display, area) = screenUnderPointer() else { return }
            let layout = settings.layout(for: display)
            guard let index = layout.index(at: Windows.pointer, in: area) else { return }
            let target = layout.zones(in: area)[index]
            // L'application termine d'abord son propre glissement.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { Windows.setFrame(current.window, target) }
        default:
            break
        }
    }

    private func screenUnderPointer() -> (DisplayInfo, CGRect)? {
        let point = Windows.pointer, areas = Windows.areas()
        guard let display = displays.first(where: {
            point.x >= CGFloat($0.x) && point.x < CGFloat($0.maxX) && point.y >= CGFloat($0.y) && point.y < CGFloat($0.maxY)
        }), let area = areas[display.id] else { return nil }
        return (display, area)
    }

    // MARK: Autre écran et règles

    /// La fenêtre active passe sur l'écran suivant, de gauche à droite, dans la zone de même rang.
    func sendToNext() {
        let ordered = displays.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
        let areas = Windows.areas()
        guard ordered.count > 1, let window = Windows.focused(), let frame = Windows.frame(window) else { return }
        let centre = CGPoint(x: frame.midX, y: frame.midY)
        let index = ordered.firstIndex {
            centre.x >= CGFloat($0.x) && centre.x < CGFloat($0.maxX) && centre.y >= CGFloat($0.y) && centre.y < CGFloat($0.maxY)
        } ?? 0
        let from = ordered[index], to = ordered[(index + 1) % ordered.count]
        guard let a = areas[from.id], let b = areas[to.id] else { return }
        Windows.setFrame(window, Zones.transfer(frame, from: a, layout: settings.layout(for: from), to: b,
                                                layout: settings.layout(for: to)))
    }

    private func launched(_ bundleID: String, _ pid: pid_t, attempt: Int = 0) {
        guard live, active, Date() >= quietUntil, let rule = rules.first(where: { $0.bundleID == bundleID }) else { return }
        guard let window = Windows.first(of: pid) else {
            // La fenêtre arrive après l'application : jusqu'à 15 secondes d'attente.
            if attempt < 30 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                    MainActor.assumeIsolated { self?.launched(bundleID, pid, attempt: attempt + 1) }
                }
            }
            return
        }
        guard let area = Windows.areas()[rule.screenID], rule.zone < rule.layout.weights.count else { return }
        Windows.setFrame(window, rule.layout.zones(in: area)[rule.zone])
    }
}
