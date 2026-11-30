import Foundation

/// Un écran branché, en coordonnées Quartz (origine en haut à gauche de l'écran principal, en points).
public struct DisplayInfo: Codable, Equatable, Identifiable, Sendable {
    /// UUID de l'écran, stable d'un redémarrage à l'autre.
    public var id: String
    public var name: String
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int
    public var millimetersWide: Double
    public var millimetersHigh: Double
    public var refresh: Double
    public var rotation: Int
    public var isMain: Bool

    public init(id: String, name: String, x: Int, y: Int, width: Int, height: Int, millimetersWide: Double = 0,
                millimetersHigh: Double = 0, refresh: Double = 0, rotation: Int = 0, isMain: Bool = false) {
        self.id = id; self.name = name; self.x = x; self.y = y; self.width = width; self.height = height
        self.millimetersWide = millimetersWide; self.millimetersHigh = millimetersHigh
        self.refresh = refresh; self.rotation = rotation; self.isMain = isMain
    }

    public var maxX: Int { x + width }
    public var maxY: Int { y + height }
    public var isPortrait: Bool { height > width }

    /// Densité en points par pouce ; nil quand l'écran ne donne pas sa taille.
    public var pointsPerInch: Int? {
        millimetersWide > 0 ? Int((Double(width) / millimetersWide * 25.4).rounded()) : nil
    }
}

public struct Placement: Codable, Equatable, Sendable {
    public var id: String
    public var x: Int
    public var y: Int
    public init(id: String, x: Int, y: Int) { self.id = id; self.x = x; self.y = y }
}

/// Positions des écrans et écran principal.
public struct Arrangement: Codable, Equatable, Sendable {
    public var placements: [Placement]
    public var mainID: String

    public init(placements: [Placement], mainID: String) { self.placements = placements; self.mainID = mainID }

    public init(_ displays: [DisplayInfo]) {
        placements = displays.map { Placement(id: $0.id, x: $0.x, y: $0.y) }.sorted { $0.id < $1.id }
        mainID = displays.first(where: \.isMain)?.id ?? displays.first?.id ?? ""
    }

    /// Les mêmes écrans sont-ils branchés ?
    public func matches(_ displays: [DisplayInfo]) -> Bool {
        Set(placements.map(\.id)) == Set(displays.map(\.id))
    }

    public func isApplied(to displays: [DisplayInfo]) -> Bool { self == Arrangement(displays) }
}

public struct Profile: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var arrangement: Arrangement
    /// Appliqué dès que ses écrans sont branchés.
    public var automatic: Bool
    /// Luminosité, contraste, volume, entrées ; nil : le profil ne les touche pas.
    public var image: [ScreenImage]?
    /// Zones et curseur ; nil : le profil ne les touche pas.
    public var wide: WideSettings?
    /// Résolutions, fréquences et rotation ; nil : le profil ne les touche pas.
    public var modes: [ScreenMode]?

    public init(id: UUID = UUID(), name: String, arrangement: Arrangement, automatic: Bool = false, image: [ScreenImage]? = nil,
                wide: WideSettings? = nil, modes: [ScreenMode]? = nil) {
        self.id = id; self.name = name; self.arrangement = arrangement; self.automatic = automatic; self.image = image
        self.wide = wide
        self.modes = modes
    }
}
