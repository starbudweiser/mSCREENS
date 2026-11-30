import CoreGraphics
import Foundation

/// Découpage d'un écran en zones : empilées sur un portrait, côte à côte sur un écran large.
public enum ZoneLayout: String, Codable, CaseIterable, Sendable {
    case halves, thirds, twoThirds, full
    case columns, quarters

    public static let portrait: [ZoneLayout] = [.halves, .thirds, .twoThirds, .full]
    public static let landscape: [ZoneLayout] = [.columns, .quarters]

    public var stacked: Bool { ZoneLayout.portrait.contains(self) }

    /// Parts relatives, de haut en bas ou de gauche à droite.
    public var weights: [Double] {
        switch self {
        case .halves: [1, 1]
        case .thirds, .columns: [1, 1, 1]
        case .twoThirds: [2, 1]
        case .full: [1]
        case .quarters: [1, 2, 1]
        }
    }

    public func zones(in area: CGRect) -> [CGRect] {
        let total = weights.reduce(0, +)
        var done = 0.0
        return weights.map { weight in
            let from = done / total, to = (done + weight) / total
            done += weight
            if stacked {
                let top = (area.height * from).rounded(), bottom = (area.height * to).rounded()
                return CGRect(x: area.minX, y: area.minY + top, width: area.width, height: bottom - top)
            }
            let left = (area.width * from).rounded(), end = (area.width * to).rounded()
            return CGRect(x: area.minX + left, y: area.minY, width: end - left, height: area.height)
        }
    }

    public func index(at point: CGPoint, in area: CGRect) -> Int? {
        zones(in: area).firstIndex {
            point.x >= $0.minX && point.x < $0.maxX && point.y >= $0.minY && point.y < $0.maxY
        }
    }
}

public enum Zones {
    /// La zone que la fenêtre occupe, à quelques points près.
    public static func occupied(_ window: CGRect, layout: ZoneLayout, in area: CGRect, tolerance: Double = 24) -> Int? {
        layout.zones(in: area).firstIndex {
            abs($0.minX - window.minX) <= tolerance && abs($0.minY - window.minY) <= tolerance
                && abs($0.width - window.width) <= tolerance && abs($0.height - window.height) <= tolerance
        }
    }

    /// Envoi sur un autre écran : une fenêtre rangée prend la zone de même rang, sinon elle garde ses proportions.
    public static func transfer(_ window: CGRect, from: CGRect, layout: ZoneLayout, to: CGRect, layout target: ZoneLayout)
        -> CGRect {
        if let index = occupied(window, layout: layout, in: from) {
            let count = layout.weights.count, goal = target.weights.count
            let mapped = count > 1 ? Int((Double(index) * Double(goal - 1) / Double(count - 1)).rounded()) : 0
            return target.zones(in: to)[mapped]
        }
        let width = (to.width * min(window.width / from.width, 1)).rounded()
        let height = (to.height * min(window.height / from.height, 1)).rounded()
        let x = from.width > window.width ? (window.minX - from.minX) / (from.width - window.width) : 0
        let y = from.height > window.height ? (window.minY - from.minY) / (from.height - window.height) : 0
        return CGRect(x: (to.minX + (to.width - width) * min(max(x, 0), 1)).rounded(),
                      y: (to.minY + (to.height - height) * min(max(y, 0), 1)).rounded(), width: width, height: height)
    }
}

/// Place donnée à une application quand elle s'ouvre.
public struct AppRule: Codable, Equatable, Identifiable, Sendable {
    public var bundleID: String
    public var name: String
    public var screenID: String
    public var layout: ZoneLayout
    public var zone: Int
    public var id: String { bundleID }

    public init(bundleID: String, name: String, screenID: String, layout: ZoneLayout, zone: Int) {
        self.bundleID = bundleID; self.name = name; self.screenID = screenID; self.layout = layout; self.zone = zone
    }
}

/// Zones et curseur gardés par un profil.
public struct WideSettings: Codable, Equatable, Sendable {
    public var portrait: ZoneLayout
    public var landscape: ZoneLayout
    public var pointer: PointerSettings
    public var snap: Bool
    /// Verrou du Dock ; renseigné dans les profils seulement.
    public var dock: DockLockSettings?

    public init(portrait: ZoneLayout = .halves, landscape: ZoneLayout = .columns, pointer: PointerSettings = PointerSettings(),
                snap: Bool = false, dock: DockLockSettings? = nil) {
        self.portrait = portrait; self.landscape = landscape; self.pointer = pointer; self.snap = snap; self.dock = dock
    }

    public func layout(for display: DisplayInfo) -> ZoneLayout { display.isPortrait ? portrait : landscape }
}
