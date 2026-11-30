import AppKit
import Combine
import mSCREENSCore
import SwiftUI

enum Page: String, CaseIterable {
    case disposition, image, wide, menus, profiles, service
    /// Pictogrammes de la maquette.
    var glyph: String {
        switch self {
        case .disposition: "▦"
        case .image: "☀"
        case .wide: "⇆"
        case .menus: "▤"
        case .profiles: "★"
        case .service: "⚙"
        }
    }
}

enum IconMode: String, CaseIterable { case menubar, dock, both, none
    var showsDock: Bool { self == .dock || self == .both }
    var showsMenuBar: Bool { self == .menubar || self == .both }
}

enum Prefs {
    static let iconMode = "iconMode", resync = "resyncMenus", watch = "watchMenus", suspended = "suspended"
    static let relaunch = "relaunchOnCrash", closeToIcon = "closeToIcon", autoInstall = "autoInstall"
    static let defaults = UserDefaults.standard
    static func register() {
        defaults.register(defaults: [resync: true, watch: true, suspended: false, relaunch: true, closeToIcon: true, autoInstall: false])
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var page = Page.disposition
    @Published private(set) var displays: [DisplayInfo] = []
    /// Disposition en cours d'édition, pas encore appliquée.
    @Published var draft: [DisplayInfo] = []
    @Published private(set) var profiles: [Profile] = []
    /// Secondes avant le retour à la disposition précédente ; nil hors confirmation.
    @Published private(set) var countdown: Int?
    @Published private(set) var failed = false
    @Published private(set) var serviceOn = false
    @Published private(set) var serviceNeedsApproval = false
    @Published var iconMode = IconMode(rawValue: Prefs.defaults.string(forKey: Prefs.iconMode) ?? "") ?? .menubar {
        didSet { Prefs.defaults.set(iconMode.rawValue, forKey: Prefs.iconMode); onIconMode?() }
    }
    /// Surveiller : relire la barre. Corriger : la resynchroniser. Suspendre arrête les deux.
    @Published var watchMenus = true { didSet { Prefs.defaults.set(watchMenus, forKey: Prefs.watch); updateResync() } }
    @Published var resyncEnabled = true { didSet { Prefs.defaults.set(resyncEnabled, forKey: Prefs.resync); updateResync() } }
    @Published var suspended = false {
        didSet {
            Prefs.defaults.set(suspended, forKey: Prefs.suspended)
            updateResync()
            image.suspended = suspended
            wide.suspended = suspended
            bar.suspended = suspended
            updateKeys()
        }
    }
    @Published var relaunchOnCrash = true {
        didSet {
            Prefs.defaults.set(relaunchOnCrash, forKey: Prefs.relaunch)
            if serviceOn { setService(true) }
        }
    }
    @Published var closeToIcon = true { didSet { Prefs.defaults.set(closeToIcon, forKey: Prefs.closeToIcon) } }
    @Published var autoInstall = false { didSet { Prefs.defaults.set(autoInstall, forKey: Prefs.autoInstall) } }

    let resync = MenuResync()
    let image = ImageController()
    let wide = WideController()
    let bar = BarController()
    private lazy var mediaKeys = MediaKeys { [weak self] screen, key, fine in self?.pressed(key, on: screen, fine: fine) }
    /// Volume d'avant la coupure du son, par écran.
    private var muted: [String: Int] = [:]
    private var watchers: Set<AnyCancellable> = []
    var onIconMode: (() -> Void)?
    var onOpenWindow: (() -> Void)?
    var onCloseWindow: (() -> Void)?
    private let store: ProfileStore
    private var previous: Arrangement?
    private var pending: Arrangement?
    private var timer: Timer?

    /// `live` faux : essais sans aucune écriture sur les écrans.
    init(live: Bool = true) {
        let folder = ProcessInfo.processInfo.environment["MSCREENS_DATA_DIR"].map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent(Bundle.main.bundleIdentifier?.hasSuffix(".dev") == true ? "mSCREENS-dev" : "mSCREENS")
        store = ProfileStore(url: folder.appendingPathComponent("profiles.json"))
        Prefs.register()
        watchMenus = Prefs.defaults.bool(forKey: Prefs.watch)
        resyncEnabled = Prefs.defaults.bool(forKey: Prefs.resync)
        suspended = Prefs.defaults.bool(forKey: Prefs.suspended)
        relaunchOnCrash = Prefs.defaults.bool(forKey: Prefs.relaunch)
        closeToIcon = Prefs.defaults.bool(forKey: Prefs.closeToIcon)
        autoInstall = Prefs.defaults.bool(forKey: Prefs.autoInstall)
        profiles = store.load()
        reload()
        refreshService()
        image.live = live
        image.suspended = suspended
        image.refresh(displays)
        wide.live = live
        wide.suspended = suspended
        wide.screensChanged(displays)
        bar.displays = displays
        bar.suspended = suspended
    }

    // MARK: Image et son

    /// Branche les touches du clavier et les horaires ; réservé à l'appli en marche.
    func startImage() {
        image.onKeys = { [weak self] in self?.updateKeys() }
        image.$screens.sink { [weak self] screens in
            self?.mediaKeys.setVolumeScreens(Set(screens.filter { $0.value(.volume) != nil }.map(\.number)))
        }
        .store(in: &watchers)
        image.startSchedules()
        bar.onDock = { [weak self] settings in self?.wide.dock = settings }
        wide.start()
        bar.start()
        updateKeys()
    }

    private func updateKeys() {
        guard image.onKeys != nil else { return }
        if image.keys && !suspended { mediaKeys.start() } else { mediaKeys.stop() }
    }

    private func pressed(_ key: MediaKeys.Key, on number: CGDirectDisplayID, fine: Bool) {
        guard let screen = image.screens.first(where: { $0.number == number }) else { return }
        switch key {
        case .brightnessUp, .brightnessDown:
            guard let value = screen.value(.brightness) else { return }
            image.set(.brightness, of: screen.id, to: Percent.stepped(value, up: key == .brightnessUp, fine: fine), announce: true)
        case .volumeUp, .volumeDown:
            guard let value = screen.value(.volume) else { return }
            muted[screen.id] = nil
            image.set(.volume, of: screen.id, to: Percent.stepped(value, up: key == .volumeUp, fine: fine), announce: true)
        case .mute:
            guard let value = screen.value(.volume) else { return }
            let target = value > 0 ? 0 : muted[screen.id] ?? 30
            muted[screen.id] = value > 0 ? value : nil
            image.set(.volume, of: screen.id, to: target, announce: true)
        }
    }

    /// Réveil : macOS peut avoir rétabli les tables gamma.
    func woke() {
        reload()
        image.refresh(displays, reset: true)
        image.checkSchedules()
        wide.woke()
        wide.screensChanged(displays)
    }

    func updateResync() {
        resync.corrects = { [weak self] in self?.resyncEnabled == true }
        if !suspended && (watchMenus || resyncEnabled) { resync.start() } else { resync.stop() }
    }

    /// Ouvre une page ; revenir à la disposition abandonne les déplacements non appliqués.
    func show(_ page: Page) {
        self.page = page
        if page == .disposition, countdown == nil { reload() }
        // Les réglages faits sur les boutons de l'écran sont relus à l'ouverture de la page.
        if page == .image { image.refresh(displays) }
    }

    /// Le dernier profil appliqué tant que sa disposition tient, sinon le premier qui correspond.
    var activeProfile: Profile? {
        let applied = profiles.filter { $0.arrangement.matches(displays) && $0.arrangement.isApplied(to: displays) }
        let last = Prefs.defaults.string(forKey: "lastProfile")
        return applied.first { $0.id.uuidString == last } ?? applied.first
    }

    func calibrate(_ id: String, _ millimeters: CGSize?) {
        let key = "calibration.\(id)"
        if let millimeters { Prefs.defaults.set([Double(millimeters.width), Double(millimeters.height)], forKey: key) }
        else { Prefs.defaults.removeObject(forKey: key) }
        let draftBefore = draft
        reload()
        wide.screensChanged(displays)
        // Les déplacements en cours sont gardés.
        draft = draft.map { d in
            var d = d
            if let old = draftBefore.first(where: { $0.id == d.id }) { d.x = old.x; d.y = old.y; d.isMain = old.isMain }
            return d
        }
    }

    // MARK: Écrans

    func reload() {
        displays = Displays.current().map { d in
            var d = d
            if let size = Prefs.defaults.array(forKey: "calibration.\(d.id)") as? [Double], size.count == 2 {
                d.millimetersWide = size[0]; d.millimetersHigh = size[1]
            }
            return d
        }
        draft = displays
    }

    /// Écrans branchés, débranchés ou déplacés.
    func screensChanged() {
        let old = displays
        let before = Set(old.map(\.id))
        reload()
        if displays != old { image.refresh(displays, reset: true) } else { image.applyGamma() }
        wide.screensChanged(displays)
        bar.displays = displays
        resync.force()
        if Set(displays.map(\.id)) != before, countdown == nil,
           let profile = ProfileStore.automatic(in: profiles, for: displays) { apply(profile) }
    }

    var hasChanges: Bool { Arrangement(draft) != Arrangement(displays) }

    func applyDraft() { apply(Arrangement(draft)) }

    func apply(_ profile: Profile) {
        guard countdown == nil, profile.arrangement.matches(displays) else { return }
        Prefs.defaults.set(profile.id.uuidString, forKey: "lastProfile")
        let moves = !profile.arrangement.isApplied(to: displays)
        apply(profile.arrangement)
        if let values = profile.image {
            image.apply(values)
            // Une entrée à confirmer sans déplacement : la page qui porte le bandeau s'ouvre.
            if !moves, image.inputCountdown != nil { onOpenWindow?(); page = .image }
        }
        if let settings = profile.wide {
            wide.settings = settings
            if let dock = settings.dock { bar.dock = dock }
        }
        objectWillChange.send()
    }

    /// Applique puis demande confirmation : sans réponse en 15 secondes, la disposition précédente revient.
    private func apply(_ target: Arrangement) {
        guard countdown == nil, !target.isApplied(to: displays) else { return }
        let before = Arrangement(displays)
        guard Displays.apply(target, permanent: false) else { failed = true; return }
        failed = false
        previous = before
        pending = target
        countdown = 15
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.countDown() } }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        reload()
        onOpenWindow?()
        page = .disposition
    }

    private func countDown() {
        guard let value = countdown else { return }
        if value <= 1 { revert() } else { countdown = value - 1 }
    }

    func keep() {
        image.keepInput()
        if let pending { Displays.apply(pending, permanent: true) }
        endConfirmation()
    }

    func revert() {
        image.revertInput()
        if let previous { Displays.apply(previous, permanent: false) }
        endConfirmation()
    }

    private func endConfirmation() {
        timer?.invalidate(); timer = nil
        previous = nil; pending = nil; countdown = nil
        reload()
    }

    // MARK: Profils

    func addProfile(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        profiles.append(Profile(name: trimmed, arrangement: Arrangement(displays), image: image.snapshot(), wide: wideSnapshot))
        Prefs.defaults.set(profiles.last?.id.uuidString, forKey: "lastProfile")
        save()
    }

    /// Activé : le profil prend les réglages d'image et de son du moment. Désactivé : il ne les touche plus.
    func setIncludesImage(_ profile: Profile, _ on: Bool) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[index].image = on ? image.snapshot() : nil
        save()
    }

    func delete(_ profile: Profile) { profiles.removeAll { $0.id == profile.id }; save() }

    func setAutomatic(_ profile: Profile, _ on: Bool) {
        // Un seul profil automatique par ensemble d'écrans.
        let screens = Set(profile.arrangement.placements.map(\.id))
        profiles = profiles.map { p in
            var p = p
            if p.id == profile.id { p.automatic = on }
            else if on, Set(p.arrangement.placements.map(\.id)) == screens { p.automatic = false }
            return p
        }
        save()
    }

    func setIncludesWide(_ profile: Profile, _ on: Bool) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[index].wide = on ? wideSnapshot : nil
        save()
    }

    private var wideSnapshot: WideSettings {
        var settings = wide.settings
        settings.dock = bar.dock
        return settings
    }

    private func save() {
        do { try store.save(profiles); failed = false } catch { failed = true }
    }

    // MARK: Service

    func refreshService() {
        serviceOn = Service.isOn
        serviceNeedsApproval = Service.needsApproval
    }

    func setService(_ on: Bool) {
        do { try Service.set(on, relaunch: relaunchOnCrash) } catch { failed = true }
        refreshService()
    }
}
