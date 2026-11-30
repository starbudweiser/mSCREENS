import AppKit
import ApplicationServices
import Carbon.HIToolbox
import mSCREENSCore

/// Icônes masquées d'un écran : les applications concernées et leur nombre.
struct HiddenReport: Identifiable, Equatable {
    var id: String
    var name: String
    var portrait: Bool
    var apps: [(pid: pid_t, name: String, count: Int)]
    var total: Int { apps.reduce(0) { $0 + $1.count } }

    static func == (a: HiddenReport, b: HiddenReport) -> Bool {
        a.id == b.id && a.apps.map(\.pid) == b.apps.map(\.pid) && a.apps.map(\.count) == b.apps.map(\.count)
    }
}

/// « Menus et Dock » : verrou du Dock, info-bulles restées affichées, icônes masquées faute de place.
@MainActor
final class BarController: NSObject, ObservableObject {
    @Published var dock = DockLockSettings() {
        didSet { Prefs.defaults.set(try? JSONEncoder().encode(dock), forKey: "bar.dock"); onDock?(dock) }
    }
    @Published var signalHidden = false { didSet { Prefs.defaults.set(signalHidden, forKey: "bar.signal"); scanHidden() } }
    @Published var shortcut = false { didSet { Prefs.defaults.set(shortcut, forKey: "bar.shortcut"); updateHotKey() } }
    @Published private(set) var stuck: [StuckTooltip] = []
    @Published private(set) var hidden: [HiddenReport] = []
    /// L'application n'a pas voulu quitter (document non enregistré, par exemple).
    @Published private(set) var relaunchFailed = false

    var onDock: ((DockLockSettings) -> Void)?
    /// Ouvre la liste sous l'icône de mSCREENS.
    var showMenu: ((NSMenu) -> Void)?
    var displays: [DisplayInfo] = [] { didSet { if displays != oldValue { scanHidden() } } }
    var suspended = false { didSet { if suspended != oldValue { updateHotKey() } } }

    private var started = false
    private var tracker = TooltipTracker()
    private var timer: Timer?
    private var ticks = 0
    private var scanning = false
    private var hotKey: HotKey?

    override init() {
        super.init()
        let defaults = Prefs.defaults
        if let data = defaults.data(forKey: "bar.dock"), let saved = try? JSONDecoder().decode(DockLockSettings.self, from: data) {
            dock = saved
        }
        signalHidden = defaults.bool(forKey: "bar.signal")
        shortcut = defaults.bool(forKey: "bar.shortcut")
    }

    func start() {
        started = true
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        onDock?(dock)
        updateHotKey()
        scanHidden()
    }

    private func tick() {
        ticks += 1
        readTooltips()
        if ticks % 15 == 0 { scanHidden() }
    }

    // MARK: Info-bulles

    func readTooltips(now: Date = Date()) {
        let list = Self.tooltipWindows(displays)
        let pointer = CGEvent(source: nil)?.location ?? .zero
        let found = tracker.update(list, pointer: pointer, now: now)
            .filter { NSRunningApplication(processIdentifier: $0.owner) != nil }
        if found != stuck { stuck = found }
    }

    /// Petites fenêtres de niveau info-bulle juste sous le haut d'un écran (là où elles restent bloquées).
    static func tooltipWindows(_ displays: [DisplayInfo]) -> [TooltipWindow] {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.compactMap { info in
            guard let layer = info[kCGWindowLayer as String] as? Int, (100 ..< 1000).contains(layer),
                  let id = info[kCGWindowNumber as String] as? Int, let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                  pid != getpid(), let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds), frame.height < 60,
                  displays.contains(where: { d in
                      frame.midX >= CGFloat(d.x) && frame.midX < CGFloat(d.maxX)
                          && (20 ... 80).contains(frame.minY - CGFloat(d.y))
                  }) else { return nil }
            return TooltipWindow(id: id, owner: pid, frame: frame)
        }
    }

    static func name(_ pid: pid_t) -> String { NSRunningApplication(processIdentifier: pid)?.localizedName ?? "?" }

    /// Les applications d'Apple ne se relancent pas d'ici.
    static func canRelaunch(_ pid: pid_t) -> Bool {
        guard let app = NSRunningApplication(processIdentifier: pid), app.bundleURL != nil else { return false }
        return app.bundleIdentifier?.hasPrefix("com.apple.") != true
    }

    /// Quitte puis rouvre l'application, sans la forcer ni lui donner le premier plan.
    func relaunch(_ pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid), let url = app.bundleURL else { return }
        relaunchFailed = false
        app.terminate()
        wait(for: app, url: url, attempt: 0)
    }

    private func wait(for app: NSRunningApplication, url: URL, attempt: Int) {
        if app.isTerminated {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = false
            NSWorkspace.shared.openApplication(at: url, configuration: configuration)
            readTooltips()
        } else if attempt < 20 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                MainActor.assumeIsolated { self?.wait(for: app, url: url, attempt: attempt + 1) }
            }
        } else {
            relaunchFailed = true
        }
    }

    // MARK: Icônes masquées

    var hiddenTotal: Int { hidden.reduce(0) { $0 + $1.total } }

    func scanHidden(then: (@MainActor () -> Void)? = nil) {
        guard started || then != nil, signalHidden || shortcut || then != nil, !scanning, MenuBarInspector.trusted else {
            if !signalHidden { hidden = [] }
            then?()
            return
        }
        scanning = true
        let displays = displays
        Task {
            let bars = await Task.detached(priority: .utility) { MenuBarInspector.bars() }.value
            let all = bars.map(\.icons)
            let reports = displays.compactMap { display -> HiddenReport? in
                let mine = bars.filter { Int($0.frame.minX) == display.x && Int($0.frame.width) == display.width }
                let counts = HiddenIcons.hidden(screen: mine.map(\.icons), all: all)
                let apps = counts.map { (pid: $0.key, name: Self.name($0.key), count: $0.value) }
                    .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                return apps.isEmpty ? nil : HiddenReport(id: display.id, name: display.name, portrait: display.isPortrait, apps: apps)
            }
            if reports != hidden { hidden = reports }
            scanning = false
            then?()
        }
    }

    private func updateHotKey() {
        guard started else { return }
        if shortcut && !suspended {
            if hotKey == nil {
                hotKey = HotKey(keyCode: HotKey.keyCode(for: "m") ?? 46, modifiers: HotKey.controlOption) { [weak self] in
                    self?.showHidden()
                }
            }
        } else {
            hotKey?.unregister()
            hotKey = nil
        }
    }

    /// Liste des icônes masquées ; un choix ouvre le menu de l'icône.
    func showHidden() {
        scanHidden { [weak self] in
            guard let self else { return }
            let menu = NSMenu()
            if hidden.isEmpty {
                menu.addItem(NSMenuItem(title: L("bar.hidden.none"), action: nil, keyEquivalent: ""))
            }
            var listed = Set<pid_t>()
            for report in hidden {
                menu.addItem(NSMenuItem.sectionHeader(title: report.name))
                for app in report.apps where listed.insert(app.pid).inserted {
                    let item = NSMenuItem(title: app.count > 1 ? "\(app.name) (\(app.count))" : app.name,
                                          action: #selector(openHidden(_:)), keyEquivalent: "")
                    item.target = self
                    item.tag = Int(app.pid)
                    item.image = NSRunningApplication(processIdentifier: app.pid)?.icon.map { icon in
                        let small = icon.copy() as! NSImage
                        small.size = NSSize(width: 16, height: 16)
                        return small
                    }
                    menu.addItem(item)
                }
            }
            showMenu?(menu)
        }
    }

    @objc private func openHidden(_ item: NSMenuItem) {
        let pid = pid_t(item.tag)
        // L'ouverture d'un menu bloque l'appel tant qu'il est affiché : hors du fil principal.
        DispatchQueue.global(qos: .userInitiated).async { MenuBarInspector.press(pid) }
    }
}

extension MenuBarInspector {
    /// Les barres de menus dessinées (une par écran et par espace) avec les icônes d'applications qu'elles portent.
    static func bars() -> [(frame: CGRect, icons: [BarIcon])] {
        var bars: [(CGRect, [BarIcon])] = []
        for agent in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent") {
            let root = AXUIElementCreateApplication(agent.processIdentifier)
            AXUIElementSetMessagingTimeout(root, 0.5)
            for window in children(root) {
                var icons: [BarIcon] = []
                for group in children(window) {
                    for child in children(group) where pid(child) != agent.processIdentifier {
                        let shown = frame(group)
                        guard shown.width > 0 else { continue }
                        let icon = BarIcon(owner: pid(child), x: shown.minX, width: shown.width)
                        if !icons.contains(icon) { icons.append(icon) }
                    }
                }
                if !icons.isEmpty { bars.append((frame(window), icons)) }
            }
        }
        return bars
    }

    /// Ouvre le menu de la première icône d'une application.
    static func press(_ owner: pid_t) {
        let app = AXUIElementCreateApplication(owner)
        AXUIElementSetMessagingTimeout(app, 1)
        guard let bar = value(app, "AXExtrasMenuBar"), CFGetTypeID(bar) == AXUIElementGetTypeID(),
              let item = children(bar as! AXUIElement).first else { return }
        AXUIElementPerformAction(item, kAXPressAction as CFString)
    }
}
