import AppKit
import mSCREENSCore
import SwiftUI

enum Page: String, CaseIterable {
    case disposition, menus, profiles, service
    /// Pictogrammes de la maquette.
    var glyph: String {
        switch self {
        case .disposition: "▦"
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
    @Published var suspended = false { didSet { Prefs.defaults.set(suspended, forKey: Prefs.suspended); updateResync() } }
    @Published var relaunchOnCrash = true {
        didSet {
            Prefs.defaults.set(relaunchOnCrash, forKey: Prefs.relaunch)
            if serviceOn { setService(true) }
        }
    }
    @Published var closeToIcon = true { didSet { Prefs.defaults.set(closeToIcon, forKey: Prefs.closeToIcon) } }
    @Published var autoInstall = false { didSet { Prefs.defaults.set(autoInstall, forKey: Prefs.autoInstall) } }

    let resync = MenuResync()
    var onIconMode: (() -> Void)?
    var onOpenWindow: (() -> Void)?
    var onCloseWindow: (() -> Void)?
    private let store: ProfileStore
    private var previous: Arrangement?
    private var pending: Arrangement?
    private var timer: Timer?

    init() {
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
    }

    func updateResync() {
        resync.corrects = { [weak self] in self?.resyncEnabled == true }
        if !suspended && (watchMenus || resyncEnabled) { resync.start() } else { resync.stop() }
    }

    /// Ouvre une page ; revenir à la disposition abandonne les déplacements non appliqués.
    func show(_ page: Page) {
        self.page = page
        if page == .disposition, countdown == nil { reload() }
    }

    var activeProfile: Profile? {
        profiles.first { $0.arrangement.matches(displays) && $0.arrangement.isApplied(to: displays) }
    }

    func calibrate(_ id: String, _ millimeters: CGSize?) {
        let key = "calibration.\(id)"
        if let millimeters { Prefs.defaults.set([Double(millimeters.width), Double(millimeters.height)], forKey: key) }
        else { Prefs.defaults.removeObject(forKey: key) }
        let draftBefore = draft
        reload()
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
        let before = Set(displays.map(\.id))
        reload()
        resync.force()
        if Set(displays.map(\.id)) != before, countdown == nil,
           let profile = ProfileStore.automatic(in: profiles, for: displays) { apply(profile) }
    }

    var hasChanges: Bool { Arrangement(draft) != Arrangement(displays) }

    func applyDraft() { apply(Arrangement(draft)) }

    func apply(_ profile: Profile) { apply(profile.arrangement) }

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
        if let pending { Displays.apply(pending, permanent: true) }
        endConfirmation()
    }

    func revert() {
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
        profiles.append(Profile(name: trimmed, arrangement: Arrangement(displays)))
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
