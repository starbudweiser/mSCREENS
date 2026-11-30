import AppKit
import ApplicationServices
import mSCREENSCore

/// Lit la position des icônes de la barre de menus (autorisation Accessibilité).
/// MenuBarAgent dessine un groupe par icône (position affichée) qui contient le bouton de l'appli (position crue).
enum MenuBarInspector {
    static var trusted: Bool { AXIsProcessTrusted() }

    private static func value(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
        var v: CFTypeRef?
        return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
    }

    private static func children(_ e: AXUIElement) -> [AXUIElement] { value(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] }

    private static func frame(_ e: AXUIElement) -> CGRect {
        var origin = CGPoint.zero, size = CGSize.zero
        if let v = value(e, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &origin) }
        if let v = value(e, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &size) }
        return CGRect(origin: origin, size: size)
    }

    private static func pid(_ e: AXUIElement) -> pid_t { var p: pid_t = 0; AXUIElementGetPid(e, &p); return p }

    static func icons() -> [IconPosition] {
        var found: [IconPosition] = []
        for agent in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent") {
            let root = AXUIElementCreateApplication(agent.processIdentifier)
            AXUIElementSetMessagingTimeout(root, 0.5)
            for window in children(root) {
                for group in children(window) {
                    for child in children(group) where pid(child) != agent.processIdentifier {
                        let role = value(child, kAXRoleAttribute) as? String
                        guard role == "AXButton" || role == "AXUnknown" else { continue }
                        let shown = frame(group), believed = frame(child)
                        guard shown.width > 0, believed.width > 0 else { continue }
                        let app = NSRunningApplication(processIdentifier: pid(child))?.localizedName ?? "?"
                        let icon = IconPosition(app: app, shownMidX: shown.midX, believedMidX: believed.midX)
                        if !found.contains(where: { $0.id == icon.id }) { found.append(icon) }
                    }
                }
            }
        }
        return found
    }
}

/// Remet les icônes à leur place : quand l'écran actif change, macOS peut afficher une icône à un endroit et laisser
/// sa fenêtre ailleurs. Faire bouger la barre à droite de ces icônes les resynchronise (essai du 29/11/2026).
/// Icône trouvée décalée, avec l'heure de la dernière lecture qui l'a montrée.
struct Detection: Identifiable {
    var app: String
    var offset: Double
    var date: Date
    var id: String { app }
}

@MainActor
final class MenuResync: ObservableObject {
    @Published private(set) var detections: [Detection] = []
    /// La correction automatique est-elle demandée ? Sinon la barre est seulement relue.
    var corrects: () -> Bool = { true }
    /// Dernière lecture de la barre : toutes les icônes et leur position.
    @Published private(set) var icons: [IconPosition] = []
    @Published private(set) var running = false

    /// Écran de la barre active, pour détecter ses changements.
    var statusItemScreen: () -> String = { "" }
    private var trigger = ResyncTrigger()
    private var timer: Timer?
    private var observers: [NSObjectProtocol] = []
    private static let nudgeName = "mSCREENS.resync"
    /// Distance au bord droit de l'icône temporaire : à droite des icônes d'applis, là où l'essai a réussi.
    private static let nudgePosition = 300.0

    func start() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        timer.tolerance = 0.3
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.force() }
            })
        }
        force()
    }

    func stop() {
        timer?.invalidate(); timer = nil
        observers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        observers = []
    }

    func force() { trigger.force(now: ProcessInfo.processInfo.systemUptime + 2) }

    private func tick() {
        let screen = "\(NSScreen.main.map(Displays.number) ?? 0)|\(statusItemScreen())"
        // Rien pendant un clic ou un glissement : la barre ne doit pas bouger sous le curseur.
        guard NSEvent.pressedMouseButtons == 0 else { return }
        if trigger.shouldRun(activeScreen: screen, now: ProcessInfo.processInfo.systemUptime) { run(manual: false) }
    }

    /// Relit la barre sans rien déplacer.
    func refresh() {
        guard !running, MenuBarInspector.trusted else { return }
        Task { read(await Self.inspect()) }
    }

    private func read(_ found: [IconPosition]) {
        icons = found
        for icon in Resync.desynced(found) {
            detections.removeAll { $0.app == icon.app }
            detections.insert(Detection(app: icon.app, offset: abs(icon.offset), date: Date()), at: 0)
        }
        if detections.count > 6 { detections.removeLast(detections.count - 6) }
    }

    /// Vérifie puis corrige. Sans autorisation Accessibilité, la correction automatique n'a lieu qu'au retour sur
    /// l'écran principal ; la correction demandée à la main a toujours lieu.
    func run(manual: Bool) {
        guard !running else { return }
        running = true
        Task {
            defer { running = false }
            if MenuBarInspector.trusted {
                read(await Self.inspect())
                guard manual || (corrects() && !Resync.desynced(icons).isEmpty) else { return }
                await nudge()
                read(await Self.inspect())
            } else {
                guard manual || (corrects() && NSScreen.main == NSScreen.screens.first) else { return }
                await nudge()
            }
        }
    }

    private static func inspect() async -> [IconPosition] {
        await Task.detached(priority: .utility) { MenuBarInspector.icons() }.value
    }

    private func nudge() async {
        UserDefaults.standard.set(Self.nudgePosition, forKey: "NSStatusItem Preferred Position \(Self.nudgeName)")
        let item = NSStatusBar.system.statusItem(withLength: 24)
        item.autosaveName = Self.nudgeName
        for length in [90.0, 24.0] {
            try? await Task.sleep(for: .milliseconds(700))
            item.length = length
        }
        try? await Task.sleep(for: .milliseconds(700))
        NSStatusBar.system.removeStatusItem(item)
        try? await Task.sleep(for: .milliseconds(500))
    }
}
