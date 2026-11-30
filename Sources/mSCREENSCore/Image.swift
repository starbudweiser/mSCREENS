import Foundation

/// Réglages d'image et de son d'un écran, en pourcentage. nil : réglage indisponible ou à ne pas toucher.
public struct ImageValues: Codable, Equatable, Sendable {
    public var brightness: Int?
    public var contrast: Int?
    public var volume: Int?
    /// Assombrissement logiciel sous le minimum de l'écran.
    public var dim: Int
    public var warmth: Int
    public var input: Int?

    public init(brightness: Int? = nil, contrast: Int? = nil, volume: Int? = nil, dim: Int = 0, warmth: Int = 0,
                input: Int? = nil) {
        self.brightness = brightness; self.contrast = contrast; self.volume = volume
        self.dim = dim; self.warmth = warmth; self.input = input
    }
}

public struct ScreenImage: Codable, Equatable, Sendable {
    public var id: String
    public var values: ImageValues
    public init(id: String, values: ImageValues) { self.id = id; self.values = values }
}

public enum Percent {
    public static func clamp(_ value: Int) -> Int { min(max(value, 0), 100) }
    public static func from(raw: Int, max: Int) -> Int { max > 0 ? clamp(Int((Double(raw) * 100 / Double(max)).rounded())) : 0 }
    public static func raw(_ percent: Int, max: Int) -> Int { Int((Double(clamp(percent)) * Double(max) / 100).rounded()) }

    /// Un appui de touche : un seizième comme macOS, un soixante-quatrième avec ⇧⌥.
    public static func stepped(_ value: Int, up: Bool, fine: Bool) -> Int {
        let step = fine ? 100.0 / 64 : 100.0 / 16
        let position = Double(value) / step
        // La valeur rejoint le cran suivant ; une valeur déjà (presque) sur un cran passe au suivant.
        let notch = up ? (position + 0.25).rounded(.down) + 1 : (position - 0.25).rounded(.up) - 1
        return clamp(Int((notch * step).rounded()))
    }
}

/// Atténuation et chaleur par la table gamma.
public enum Gamma {
    /// Facteur de lumière. `software` : luminosité faite en logiciel (écran sans DDC), nil sinon. Jamais noir.
    public static func light(software: Int?, dim: Int) -> Double {
        let base = software.map { 0.15 + 0.85 * Double(Percent.clamp($0)) / 100 } ?? 1
        return max(0.1, base * (1 - 0.85 * Double(Percent.clamp(dim)) / 100))
    }

    public static func gains(light: Double, warmth: Int) -> (red: Double, green: Double, blue: Double) {
        let w = Double(Percent.clamp(warmth)) / 100
        return (light, light * (1 - 0.22 * w), light * (1 - 0.5 * w))
    }
}

/// Luminosité liée : chaque écran garde son écart avec les autres, même après avoir buté à 0 ou 100.
public enum LinkedBrightness {
    public static func offsets(_ values: [String: Int], reference: String) -> [String: Int] {
        guard let base = values[reference] else { return [:] }
        return values.mapValues { $0 - base }
    }

    public static func apply(_ value: Int, to changed: String, screens: [String], offsets: [String: Int]) -> [String: Int] {
        let base = Percent.clamp(value) - (offsets[changed] ?? 0)
        return Dictionary(screens.map { ($0, $0 == changed ? Percent.clamp(value) : Percent.clamp(base + (offsets[$0] ?? 0))) },
                          uniquingKeysWith: { a, _ in a })
    }
}

/// Réglage appliqué chaque jour à heure fixe.
public struct Schedule: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable { case evening, day }
    public var kind: Kind
    public var hour: Int
    public var minute: Int
    public var brightness: Int
    public var warmth: Int
    public var enabled: Bool
    public var id: Kind { kind }

    public init(kind: Kind, hour: Int, minute: Int, brightness: Int, warmth: Int, enabled: Bool = false) {
        self.kind = kind; self.hour = hour; self.minute = minute
        self.brightness = brightness; self.warmth = warmth; self.enabled = enabled
    }

    public static let defaults = [Schedule(kind: .evening, hour: 21, minute: 0, brightness: 30, warmth: 45),
                                  Schedule(kind: .day, hour: 8, minute: 0, brightness: 62, warmth: 0)]

    /// L'horaire passé le plus récemment dans l'intervalle ]après, jusqu'à] : après une veille, seul le dernier compte.
    public static func due(_ schedules: [Schedule], after: Date, through: Date, calendar: Calendar = .current) -> Schedule? {
        let passed = schedules.filter(\.enabled).compactMap { schedule -> (Schedule, Date)? in
            let time = DateComponents(hour: schedule.hour, minute: schedule.minute, second: 0)
            // Dernière occurrence au plus tard à `through`.
            guard let date = calendar.nextDate(after: through.addingTimeInterval(1), matching: time, matchingPolicy: .nextTime,
                                               direction: .backward), date > after else { return nil }
            return (schedule, date)
        }
        return passed.max { $0.1 < $1.1 }?.0
    }
}
