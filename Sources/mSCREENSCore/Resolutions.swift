import Foundation

/// Un mode d'affichage : taille en points, taille réelle en pixels (HiDPI quand elle est plus grande), fréquence.
public struct DisplayModeInfo: Codable, Equatable, Hashable, Sendable {
    public var width: Int
    public var height: Int
    public var pixelWidth: Int
    public var pixelHeight: Int
    public var refresh: Double
    /// Définition réelle de la dalle.
    public var native: Bool

    public init(width: Int, height: Int, pixelWidth: Int? = nil, pixelHeight: Int? = nil, refresh: Double, native: Bool = false) {
        self.width = width; self.height = height
        self.pixelWidth = pixelWidth ?? width; self.pixelHeight = pixelHeight ?? height
        self.refresh = refresh; self.native = native
    }

    public var hiDPI: Bool { pixelWidth > width }

    /// Deux modes qui s'affichent pareil dans la liste (59,94 et 60 Hz par exemple).
    public func same(_ other: DisplayModeInfo) -> Bool {
        width == other.width && height == other.height && pixelWidth == other.pixelWidth
            && Int(refresh.rounded()) == Int(other.refresh.rounded())
    }
}

public enum Modes {
    /// Lignes du tableau : le mode en cours d'abord, puis les autres du plus grand au plus petit, sans doublon.
    public static func rows(_ modes: [DisplayModeInfo], current: DisplayModeInfo?) -> [DisplayModeInfo] {
        let sorted = modes.sorted {
            ($0.width * $0.height, $0.refresh, $0.hiDPI ? 1 : 0) > ($1.width * $1.height, $1.refresh, $1.hiDPI ? 1 : 0)
        }
        var rows = current.map { [$0] } ?? []
        for mode in sorted where !rows.contains(where: { $0.same(mode) }) { rows.append(mode) }
        return rows
    }

    /// Le mode disponible qui correspond à celui d'un profil : même taille et même densité, fréquence la plus proche.
    public static func match(_ wanted: DisplayModeInfo, in modes: [DisplayModeInfo]) -> DisplayModeInfo? {
        modes.filter { $0.width == wanted.width && $0.height == wanted.height && $0.pixelWidth == wanted.pixelWidth }
            .min { abs($0.refresh - wanted.refresh) < abs($1.refresh - wanted.refresh) }
    }
}

/// Résolution, fréquence et rotation d'un écran, telles qu'un profil les garde.
public struct ScreenMode: Codable, Equatable, Sendable {
    public var id: String
    public var mode: DisplayModeInfo
    public var rotation: Int
    public init(id: String, mode: DisplayModeInfo, rotation: Int) { self.id = id; self.mode = mode; self.rotation = rotation }

    /// Faut-il changer quelque chose par rapport à l'état actuel ?
    public func differs(from other: ScreenMode) -> Bool { rotation != other.rotation || !mode.same(other.mode) }
}
