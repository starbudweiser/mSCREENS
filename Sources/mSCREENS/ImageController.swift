import AppKit
import mSCREENSCore

/// Réglage d'image montré par un curseur.
enum ImageSetting: String, CaseIterable { case brightness, contrast, volume, dim, warmth }

/// Un écran vu par la page « Image et son » et le panneau.
struct ImageScreen: Identifiable, Equatable {
    enum Link: Equatable { case checking, ddc, software }
    var id: String
    var name: String
    var number: CGDirectDisplayID
    var link = Link.checking
    var values = ImageValues(brightness: 100)
    /// Maximum de chaque réglage matériel qui répond.
    var maxima: [VCP: Int] = [:]
    var inputs: [Int] = []

    func value(_ setting: ImageSetting) -> Int? {
        switch setting {
        case .brightness: link == .checking ? nil : values.brightness
        case .contrast: link == .ddc && maxima[.contrast] != nil ? values.contrast : nil
        case .volume: link == .ddc && maxima[.volume] != nil ? values.volume : nil
        case .dim: values.dim
        case .warmth: values.warmth
        }
    }
}

@MainActor
final class ImageController: ObservableObject {
    @Published private(set) var screens: [ImageScreen] = []
    @Published var linked = false {
        didSet {
            Prefs.defaults.set(linked, forKey: "image.linked")
            if linked, !oldValue { offsets = currentOffsets(); Prefs.defaults.set(offsets, forKey: "image.offsets") }
        }
    }
    @Published var keys = false { didSet { Prefs.defaults.set(keys, forKey: "image.keys"); onKeys?() } }
    @Published var indicator = true { didSet { Prefs.defaults.set(indicator, forKey: "image.indicator") } }
    @Published var schedules = Schedule.defaults {
        didSet { Prefs.defaults.set(try? JSONEncoder().encode(schedules), forKey: "image.schedules") }
    }
    /// Entrée vidéo changée, en attente de confirmation.
    @Published private(set) var inputCountdown: Int?

    var onKeys: (() -> Void)?
    /// Montre l'indicateur sur un écran (réglage, valeur).
    var showIndicator: ((ImageScreen, ImageSetting, Int) -> Void)?
    /// Faux pour les captures et l'autotest : aucune écriture sur les écrans.
    var live = true
    var suspended = false { didSet { if suspended != oldValue { applyGamma() } } }

    private var channels: [String: DDCChannel] = [:]
    private var offsets: [String: Int] = [:]
    private var pending: [String: [VCP: Int]] = [:]
    private var writing = false
    private var originals: [CGDirectDisplayID: [[CGGammaValue]]] = [:]
    private var previousInput: (id: String, value: Int, channel: DDCChannel)?
    /// Réglages d'un profil en attente de la réponse d'un écran qui vient d'être branché.
    private var deferred: [String: ImageValues] = [:]
    private var inputTimer: Timer?
    private var scheduleTimer: Timer?
    private var checked = Date()
    private var generation = 0
    /// Écrans réglés depuis le début de la lecture en cours : sa réponse ne doit pas écraser ces valeurs.
    private var touched: Set<String> = []

    init() {
        let defaults = Prefs.defaults
        defaults.register(defaults: ["image.indicator": true])
        linked = defaults.bool(forKey: "image.linked")
        keys = defaults.bool(forKey: "image.keys")
        indicator = defaults.bool(forKey: "image.indicator")
        offsets = defaults.dictionary(forKey: "image.offsets") as? [String: Int] ?? [:]
        if let data = defaults.data(forKey: "image.schedules"), let saved = try? JSONDecoder().decode([Schedule].self, from: data) {
            schedules = saved
        }
    }

    func startSchedules() {
        checked = Date()
        let timer = Timer(timeInterval: 20, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.checkSchedules() } }
        RunLoop.main.add(timer, forMode: .common)
        scheduleTimer = timer
    }

    func checkSchedules(now: Date = Date()) {
        defer { checked = now }
        guard live, !suspended, let due = Schedule.due(schedules, after: checked, through: now) else { return }
        if linked, let main = screens.first {
            set(.brightness, of: main.id, to: due.brightness, announce: true)
        } else {
            for screen in screens { set(.brightness, of: screen.id, to: due.brightness, announce: true, follow: false) }
        }
        for screen in screens { set(.warmth, of: screen.id, to: due.warmth) }
    }

    // MARK: Détection

    /// Relit les écrans branchés puis interroge chacun par DDC, en tâche de fond.
    /// `reset` : les écrans ont changé, les tables gamma relevées ne valent plus.
    func refresh(_ displays: [DisplayInfo], reset: Bool = false) {
        generation += 1
        touched = []
        let current = generation
        let numbers = Displays.numbers()
        screens = displays.compactMap { display in
            guard let number = numbers[display.id] else { return nil }
            if var old = screens.first(where: { $0.id == display.id }) { old.number = number; old.name = display.name; return old }
            var screen = ImageScreen(id: display.id, name: display.name, number: number)
            let soft = Prefs.defaults.dictionary(forKey: "image.soft.\(display.id)") as? [String: Int] ?? [:]
            screen.values = ImageValues(brightness: soft["brightness"] ?? 100, dim: soft["dim"] ?? 0, warmth: soft["warmth"] ?? 0)
            return screen
        }
        if live { if reset { resetGamma() }; applyGamma() }
        let targets = screens.map { s in
            (id: s.id, identity: EDIDIdentity(vendor: CGDisplayVendorNumber(s.number), model: CGDisplayModelNumber(s.number),
                                              serial: CGDisplaySerialNumber(s.number)))
        }
        DDCService.queue.async { [weak self] in
            let channels = DDCService.channels(for: targets)
            for target in targets {
                var values: [VCP: (current: Int, max: Int)] = [:]
                var inputs: [Int] = []
                if let channel = channels[target.id], let brightness = channel.read(.brightness) {
                    values[.brightness] = brightness
                    for code in [VCP.contrast, .volume, .input] { values[code] = channel.read(code) }
                    if values[.input] != nil, let text = channel.capabilities() {
                        inputs = DDCProtocol.supportedValues(of: .input, in: text)
                    }
                }
                let channel = channels[target.id]
                let result = values
                let list = inputs
                DispatchQueue.main.async {
                    guard let self, self.generation == current else { return }
                    self.received(target.id, channel: channel, values: result, inputs: list)
                }
            }
        }
    }

    private func received(_ id: String, channel: DDCChannel?, values: [VCP: (current: Int, max: Int)], inputs: [Int]) {
        // Pendant la confirmation d'une entrée, l'écran peut ne plus répondre : son canal est gardé.
        guard previousInput?.id != id, let index = screens.firstIndex(where: { $0.id == id }) else { return }
        var screen = screens[index]
        if touched.contains(id), screen.link == .ddc { return }
        if let brightness = values[.brightness] {
            channels[id] = channel
            screen.link = .ddc
            screen.maxima = values.mapValues(\.max)
            screen.values.brightness = Percent.from(raw: brightness.current, max: brightness.max)
            screen.values.contrast = values[.contrast].map { Percent.from(raw: $0.current, max: $0.max) }
            screen.values.volume = values[.volume].map { Percent.from(raw: $0.current, max: $0.max) }
            // Certains écrans placent d'autres informations dans l'octet haut.
            screen.values.input = values[.input].map { $0.current & 0xff }
            let current = screen.values.input.map { [$0] } ?? []
            screen.inputs = inputs.isEmpty ? current : inputs + current.filter { !inputs.contains($0) }
        } else {
            channels[id] = nil
            screen.link = .software
            screen.maxima = [:]
            screen.inputs = []
        }
        screens[index] = screen
        if live { applyGamma() }
        if let wanted = deferred.removeValue(forKey: id) { apply([ScreenImage(id: id, values: wanted)]) }
    }

    // MARK: Réglages

    /// `announce` : montrer l'indicateur. `follow` : entraîner les écrans liés.
    func set(_ setting: ImageSetting, of id: String, to value: Int, announce: Bool = false, follow: Bool = true) {
        let value = Percent.clamp(value)
        guard setting == .brightness, linked, follow, screens.count > 1 else {
            store(setting, id, value, announce: announce)
            return
        }
        let ids = screens.map(\.id)
        if !ids.allSatisfy({ offsets[$0] != nil }) { offsets = currentOffsets(); Prefs.defaults.set(offsets, forKey: "image.offsets") }
        for (screen, level) in LinkedBrightness.apply(value, to: id, screens: ids, offsets: offsets) {
            store(setting, screen, level, announce: announce)
        }
    }

    private func store(_ setting: ImageSetting, _ id: String, _ value: Int, announce: Bool) {
        guard let index = screens.firstIndex(where: { $0.id == id }), screens[index].value(setting) != nil else { return }
        if screens[index].value(setting) != value {
            touched.insert(id)
            switch setting {
            case .brightness: screens[index].values.brightness = value
            case .contrast: screens[index].values.contrast = value
            case .volume: screens[index].values.volume = value
            case .dim: screens[index].values.dim = value
            case .warmth: screens[index].values.warmth = value
            }
            let screen = screens[index]
            let code: VCP? = [.brightness: VCP.brightness, .contrast: .contrast, .volume: .volume][setting]
            if screen.link == .ddc, let code, let max = screen.maxima[code] {
                write(id, code, Percent.raw(value, max: max))
            } else {
                saveSoft(screen)
                if live { applyGamma() }
            }
        }
        if announce, indicator { showIndicator?(screens[index], setting, value) }
    }

    private func saveSoft(_ screen: ImageScreen) {
        guard live else { return }
        var soft = ["dim": screen.values.dim, "warmth": screen.values.warmth]
        let key = "image.soft.\(screen.id)"
        // La luminosité logicielle ne remplace pas celle gardée quand l'écran répond par DDC.
        soft["brightness"] = screen.link == .software ? screen.values.brightness
            : (Prefs.defaults.dictionary(forKey: key) as? [String: Int])?["brightness"]
        Prefs.defaults.set(soft, forKey: key)
    }

    /// Une écriture à la fois ; pendant un glissement, seule la dernière valeur de chaque réglage part.
    private func write(_ id: String, _ code: VCP, _ raw: Int) {
        guard live else { return }
        pending[id, default: [:]][code] = raw
        drain()
    }

    private func drain() {
        guard !writing, let (id, values) = pending.first, let (code, raw) = values.first else { return }
        pending[id]?[code] = nil
        if pending[id]?.isEmpty == true { pending[id] = nil }
        guard let channel = channels[id] else { return drain() }
        writing = true
        DDCService.queue.async { [weak self] in
            channel.write(code, value: raw)
            usleep(20_000)
            DispatchQueue.main.async { self?.writing = false; self?.drain() }
        }
    }

    private func currentOffsets() -> [String: Int] {
        guard let reference = screens.first?.id else { return [:] }
        return LinkedBrightness.offsets(Dictionary(screens.compactMap { s in s.values.brightness.map { (s.id, $0) } },
                                                   uniquingKeysWith: { a, _ in a }), reference: reference)
    }

    /// Écarts affichés sous « Lier la luminosité » : conservés quand c'est lié, actuels sinon.
    var shownOffsets: [Int] {
        let values = linked && screens.allSatisfy({ offsets[$0.id] != nil }) ? offsets : currentOffsets()
        guard let first = screens.first.flatMap({ values[$0.id] }) else { return [] }
        return screens.dropFirst().compactMap { values[$0.id].map { $0 - first } }
    }

    // MARK: Entrée vidéo

    /// Change l'entrée puis demande confirmation : sans réponse en 15 secondes, l'ancienne entrée est redemandée.
    func switchInput(of id: String, to value: Int) {
        guard inputCountdown == nil, let index = screens.firstIndex(where: { $0.id == id }),
              let before = screens[index].values.input, before != value, let channel = channels[id] else { return }
        previousInput = (id, before, channel)
        screens[index].values.input = value
        write(id, .input, value)
        inputCountdown = 15
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let left = self.inputCountdown else { return }
                if left <= 1 { self.revertInput() } else { self.inputCountdown = left - 1 }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        inputTimer = timer
    }

    func keepInput() {
        inputTimer?.invalidate(); inputTimer = nil
        previousInput = nil; inputCountdown = nil
    }

    func revertInput() {
        if let previous = previousInput {
            if let index = screens.firstIndex(where: { $0.id == previous.id }) { screens[index].values.input = previous.value }
            // Écrit sur le canal mémorisé : l'écran a pu disparaître de macOS en changeant d'entrée.
            if live { DDCService.queue.async { previous.channel.write(.input, value: previous.value) } }
        }
        keepInput()
    }

    /// Avant de quitter : l'écriture doit partir avant la fin du processus.
    func shutDown() {
        if inputCountdown != nil { revertInput() }
        DDCService.queue.sync {}
        resetGamma()
    }

    // MARK: Profils

    func snapshot() -> [ScreenImage] {
        screens.map { screen in
            var values = screen.values
            values.contrast = screen.value(.contrast)
            values.volume = screen.value(.volume)
            return ScreenImage(id: screen.id, values: values)
        }
    }

    func apply(_ image: [ScreenImage]) {
        for entry in image {
            let v = entry.values
            if screens.first(where: { $0.id == entry.id })?.link == .checking { deferred[entry.id] = v; continue }
            for (setting, value) in [(ImageSetting.brightness, v.brightness), (.contrast, v.contrast), (.volume, v.volume),
                                     (.dim, v.dim), (.warmth, v.warmth)] {
                if let value { set(setting, of: entry.id, to: value, follow: false) }
            }
            if let input = v.input { switchInput(of: entry.id, to: input) }
        }
    }

    // MARK: Gamma

    /// Rétablit les tables de macOS si mSCREENS en a modifié, puis les oublie.
    func resetGamma() {
        if !originals.isEmpty { CGDisplayRestoreColorSyncSettings() }
        originals = [:]
    }

    /// Multiplie la table d'origine de chaque écran (calibration comprise) par les gains voulus.
    func applyGamma() {
        guard live else { return }
        let wanted = screens.map { screen -> (ImageScreen, (red: Double, green: Double, blue: Double)) in
            let light = suspended ? 1 : Gamma.light(software: screen.link == .software ? screen.values.brightness : nil,
                                                    dim: screen.values.dim)
            return (screen, Gamma.gains(light: light, warmth: suspended ? 0 : screen.values.warmth))
        }
        let neutral: ((red: Double, green: Double, blue: Double)) -> Bool = { $0.red == 1 && $0.green == 1 && $0.blue == 1 }
        // Un écran redevenu neutre : tout est rétabli, puis les autres sont réappliqués.
        if wanted.contains(where: { originals[$0.0.number] != nil && neutral($0.1) }) {
            CGDisplayRestoreColorSyncSettings()
        }
        for (screen, gains) in wanted {
            if neutral(gains) { originals[screen.number] = nil; continue }
            if originals[screen.number] == nil {
                var count: UInt32 = 0
                var red = [CGGammaValue](repeating: 0, count: 1024), green = red, blue = red
                guard CGGetDisplayTransferByTable(screen.number, 1024, &red, &green, &blue, &count) == .success, count > 0
                else { continue }
                originals[screen.number] = [red, green, blue].map { Array($0.prefix(Int(count))) }
            }
            guard let table = originals[screen.number] else { continue }
            let red = table[0].map { $0 * Float(gains.red) }, green = table[1].map { $0 * Float(gains.green) }
            let blue = table[2].map { $0 * Float(gains.blue) }
            CGSetDisplayTransferByTable(screen.number, UInt32(red.count), red, green, blue)
        }
    }
}
