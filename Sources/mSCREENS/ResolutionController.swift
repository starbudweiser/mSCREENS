import AppKit
import mSCREENSCore

/// Modes (CoreGraphics) et orientation (MonitorPanel, API privée, essayée le 30/11/2026).
@MainActor
enum DisplayModes {
    private static func info(_ mode: CGDisplayMode) -> DisplayModeInfo {
        // kDisplayModeNativeFlag.
        DisplayModeInfo(width: mode.width, height: mode.height, pixelWidth: mode.pixelWidth, pixelHeight: mode.pixelHeight,
                        refresh: mode.refreshRate, native: mode.ioFlags & 0x0200_0000 != 0)
    }

    private static func all(_ id: CGDirectDisplayID) -> [CGDisplayMode] {
        let options = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
        return (CGDisplayCopyAllDisplayModes(id, options) as? [CGDisplayMode] ?? []).filter { $0.isUsableForDesktopGUI() }
    }

    static func list(_ id: CGDirectDisplayID) -> [DisplayModeInfo] { all(id).map(info) }

    static func current(_ id: CGDirectDisplayID) -> DisplayModeInfo? { CGDisplayCopyDisplayMode(id).map(info) }

    /// `permanent` faux : macOS revient seul à la configuration enregistrée si l'application s'arrête.
    @discardableResult
    static func apply(_ wanted: DisplayModeInfo, to id: CGDirectDisplayID, permanent: Bool) -> Bool {
        guard let mode = all(id).first(where: { info($0) == wanted }) ?? all(id).first(where: { info($0).same(wanted) }) else {
            return false
        }
        var config: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&config) == .success else { return false }
        guard CGConfigureDisplayWithDisplayMode(config, id, mode, nil) == .success else {
            CGCancelDisplayConfiguration(config)
            return false
        }
        return CGCompleteDisplayConfiguration(config, permanent ? .permanently : .forAppOnly) == .success
    }

    // MARK: Orientation

    private static let monitorPanel: Bool = {
        dlopen("/System/Library/PrivateFrameworks/MonitorPanel.framework/MonitorPanel", RTLD_NOW) != nil
    }()

    private static func panel(_ id: CGDirectDisplayID) -> NSObject? {
        guard monitorPanel, let type = NSClassFromString("MPDisplayMgr") as? NSObject.Type else { return nil }
        let manager = type.init()
        guard manager.responds(to: NSSelectorFromString("displays")) else { return nil }
        return (manager.value(forKey: "displays") as? [NSObject])?.first {
            $0.responds(to: NSSelectorFromString("displayID")) && ($0.value(forKey: "displayID") as? NSNumber)?.uint32Value == id
        }
    }

    static func canRotate(_ id: CGDirectDisplayID) -> Bool {
        guard let display = panel(id), display.responds(to: NSSelectorFromString("setOrientation:")),
              display.responds(to: NSSelectorFromString("canChangeOrientation")) else { return false }
        return (display.value(forKey: "canChangeOrientation") as? NSNumber)?.boolValue ?? false
    }

    /// Orientation lue en direct : `CGDisplayRotation` peut rester en retard après une rotation.
    static func orientation(_ id: CGDirectDisplayID) -> Int? {
        guard let display = panel(id), display.responds(to: NSSelectorFromString("orientation")) else { return nil }
        return (display.value(forKey: "orientation") as? NSNumber)?.intValue
    }

    static func rotate(_ id: CGDirectDisplayID, to degrees: Int) -> Bool {
        guard canRotate(id), let display = panel(id) else { return false }
        let selector = NSSelectorFromString("setOrientation:")
        typealias Function = @convention(c) (AnyObject, Selector, Int32) -> Void
        unsafeBitCast(display.method(for: selector), to: Function.self)(display, selector, Int32(degrees))
        return true
    }
}

/// Un écran de la page « Résolutions ».
struct ModeScreen: Identifiable, Equatable {
    var id: String
    var name: String
    var number: CGDirectDisplayID
    var isMain: Bool
    var current: DisplayModeInfo?
    var rows: [DisplayModeInfo]
    var rotation: Int
    var canRotate: Bool
}

@MainActor
final class ResolutionController: ObservableObject {
    @Published private(set) var screens: [ModeScreen] = []
    /// Secondes avant le retour à l'affichage précédent ; nil hors confirmation.
    @Published private(set) var countdown: Int?
    @Published private(set) var failed = false
    /// La rotation demande-t-elle confirmation ? Les changements de résolution la demandent toujours.
    @Published var confirmRotation = true { didSet { Prefs.defaults.set(confirmRotation, forKey: "modes.confirmRotation") } }

    /// Faux pour les essais sans fenêtre : aucun changement d'affichage.
    var live = true
    private var previous: [ScreenMode] = []
    private var timer: Timer?

    init() {
        Prefs.defaults.register(defaults: ["modes.confirmRotation": true])
        confirmRotation = Prefs.defaults.bool(forKey: "modes.confirmRotation")
    }

    func refresh(_ displays: [DisplayInfo]) {
        let numbers = Displays.numbers()
        screens = displays.compactMap { display in
            guard let number = numbers[display.id] else { return nil }
            let current = DisplayModes.current(number)
            return ModeScreen(id: display.id, name: display.name, number: number, isMain: display.isMain, current: current,
                              rows: Modes.rows(DisplayModes.list(number), current: current),
                              rotation: DisplayModes.orientation(number) ?? display.rotation,
                              canRotate: DisplayModes.canRotate(number))
        }
    }

    func snapshot() -> [ScreenMode] {
        screens.compactMap { s in s.current.map { ScreenMode(id: s.id, mode: $0, rotation: s.rotation) } }
    }

    func setMode(_ mode: DisplayModeInfo, of id: String) {
        guard let state = snapshot().first(where: { $0.id == id }) else { return }
        change([ScreenMode(id: id, mode: mode, rotation: state.rotation)], confirm: true)
    }

    func setRotation(_ degrees: Int, of id: String) {
        guard let state = snapshot().first(where: { $0.id == id }) else { return }
        change([ScreenMode(id: id, mode: state.mode, rotation: degrees)], confirm: confirmRotation)
    }

    /// Applique ce qui diffère. `confirm` : sans réponse en 15 secondes, l'état précédent revient.
    /// Vrai si quelque chose change.
    @discardableResult
    func change(_ wanted: [ScreenMode], confirm: Bool, ownBanner: Bool = true, then: (@MainActor () -> Void)? = nil) -> Bool {
        let before = snapshot()
        let changes = wanted.filter { target in before.contains { $0.id == target.id && target.differs(from: $0) } }
        guard countdown == nil, live, !changes.isEmpty else { return false }
        failed = false
        previous = before.filter { state in changes.contains { $0.id == state.id } }
        apply(changes, permanent: !confirm, then: then)
        if confirm && ownBanner { startCountdown() }
        return true
    }

    /// La rotation d'abord : elle change les modes disponibles, qu'on applique une fois l'écran revenu.
    private func apply(_ targets: [ScreenMode], permanent: Bool, then: (@MainActor () -> Void)? = nil) {
        var rotated = false
        for target in targets {
            guard let screen = screens.first(where: { $0.id == target.id }),
                  (DisplayModes.orientation(screen.number) ?? screen.rotation) != target.rotation else { continue }
            if DisplayModes.rotate(screen.number, to: target.rotation) { rotated = true } else { failed = true }
        }
        let finish: @MainActor () -> Void = { [weak self] in
            guard let self else { return }
            let numbers = Displays.numbers()
            for target in targets {
                guard let number = numbers[target.id], let now = DisplayModes.current(number), !now.same(target.mode) else { continue }
                // Après une rotation seule, le mode demandé (ancienne orientation) n'existe plus : il est ignoré.
                if let mode = Modes.match(target.mode, in: DisplayModes.list(number)) {
                    if !DisplayModes.apply(mode, to: number, permanent: permanent) { failed = true }
                } else if !rotated {
                    failed = true
                }
            }
            refresh(Displays.current())
            then?()
        }
        if rotated { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { MainActor.assumeIsolated(finish) } } else { finish() }
    }

    private func startCountdown() {
        countdown = 15
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let left = self.countdown else { return }
                if left <= 1 { self.revert() } else { self.countdown = left - 1 }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func keep() {
        let kept = snapshot().filter { state in previous.contains { $0.id == state.id } }
        for state in kept {
            if let screen = screens.first(where: { $0.id == state.id }) {
                DisplayModes.apply(state.mode, to: screen.number, permanent: true)
            }
        }
        end()
    }

    func revert() {
        let back = previous
        end()
        if !back.isEmpty { apply(back, permanent: true) }
    }

    private func end() {
        timer?.invalidate(); timer = nil
        previous = []; countdown = nil
    }
}
