import CoreGraphics
import Foundation

/// Verrou du Dock : macOS le déplace quand le curseur pousse contre le bord d'un autre écran. Le curseur est retenu à
/// quelques points de ce bord, sauf là où un écran voisin prolonge le passage.
public struct DockLockSettings: Codable, Equatable, Sendable {
    public var locked: Bool
    public var allowOption: Bool
    public init(locked: Bool = false, allowOption: Bool = false) { self.locked = locked; self.allowOption = allowOption }
}

public enum DockEdge: String, Sendable { case bottom, left, right }

public enum DockLock {
    /// Position corrigée, ou nil si le curseur n'est pas contre le bord d'un écran à protéger.
    public static func clamp(_ p: CGPoint, displays: [DisplayInfo], keep: String, edge: DockEdge) -> CGPoint? {
        func screen(_ x: CGFloat, _ y: CGFloat) -> DisplayInfo? {
            displays.first { x >= CGFloat($0.x) && x < CGFloat($0.maxX) && y >= CGFloat($0.y) && y < CGFloat($0.maxY) }
        }
        guard displays.contains(where: { $0.id == keep }), let d = screen(p.x, p.y), d.id != keep else { return nil }
        switch edge {
        case .bottom:
            guard p.y >= CGFloat(d.maxY) - 2, screen(p.x, CGFloat(d.maxY)) == nil else { return nil }
            return CGPoint(x: p.x, y: CGFloat(d.maxY) - 3)
        case .left:
            guard p.x < CGFloat(d.x) + 2, screen(CGFloat(d.x) - 1, p.y) == nil else { return nil }
            return CGPoint(x: CGFloat(d.x) + 2, y: p.y)
        case .right:
            guard p.x >= CGFloat(d.maxX) - 2, screen(CGFloat(d.maxX), p.y) == nil else { return nil }
            return CGPoint(x: CGFloat(d.maxX) - 3, y: p.y)
        }
    }
}

/// Une icône dessinée sur une barre de menus.
public struct BarIcon: Equatable, Sendable {
    public var owner: Int32
    public var x: Double
    public var width: Double
    public init(owner: Int32, x: Double, width: Double) { self.owner = owner; self.x = x; self.width = width }
}

public enum ScreenName {
    /// « BenQ PD3420Q » devient « BenQ » quand le reste n'est qu'une référence ; sinon le nom entier.
    public static func short(_ name: String) -> String {
        let words = name.split(separator: " ")
        guard words.count == 2, words[1].contains(where: \.isNumber) else { return name }
        return String(words[0])
    }
}

public enum HiddenIcons {
    /// Les icônes réellement visibles : faute de place, macOS empile les autres au même endroit.
    public static func visible(_ icons: [BarIcon]) -> [BarIcon] {
        icons.indices.filter { i in
            !icons.indices.contains { j in
                guard i != j else { return false }
                let a = icons[i], b = icons[j]
                let shared = min(a.x + a.width, b.x + b.width) - max(a.x, b.x)
                return shared > min(a.width, b.width) / 2
            }
        }
        .map { icons[$0] }
    }

    /// Nombre d'icônes masquées par application sur un écran. `screen` : les barres connues de cet écran (une par
    /// espace) ; `all` : les barres de tous les écrans, qui disent combien d'icônes chaque application possède.
    public static func hidden(screen: [[BarIcon]], all: [[BarIcon]]) -> [Int32: Int] {
        // La barre la mieux garnie de l'écran fait foi.
        guard let best = screen.map(visible).max(by: { $0.count < $1.count }) else { return [:] }
        func counts(_ icons: [BarIcon]) -> [Int32: Int] { icons.reduce(into: [:]) { $0[$1.owner, default: 0] += 1 } }
        let owned = all.map(counts).reduce(into: [Int32: Int]()) { result, bar in
            result.merge(bar, uniquingKeysWith: max)
        }
        let shown = counts(best)
        return owned.reduce(into: [:]) { result, entry in
            let missing = entry.value - (shown[entry.key] ?? 0)
            if missing > 0 { result[entry.key] = missing }
        }
    }
}

/// Fenêtre d'info-bulle repérée sous une barre de menus.
public struct TooltipWindow: Equatable, Sendable, Identifiable {
    public var id: Int
    public var owner: Int32
    public var frame: CGRect
    public init(id: Int, owner: Int32, frame: CGRect) { self.id = id; self.owner = owner; self.frame = frame }
}

public struct StuckTooltip: Equatable, Sendable, Identifiable {
    public var owner: Int32
    public var since: Date
    public var id: Int32 { owner }
}

/// Une info-bulle est bloquée quand elle reste affichée alors que le curseur est ailleurs depuis un moment.
public struct TooltipTracker: Sendable {
    public var delay: TimeInterval
    private var seen: [Int: (first: Date, away: Date?)] = [:]

    public init(delay: TimeInterval = 8) { self.delay = delay }

    public mutating func update(_ windows: [TooltipWindow], pointer: CGPoint, now: Date) -> [StuckTooltip] {
        var next: [Int: (first: Date, away: Date?)] = [:]
        var stuck: [Int32: Date] = [:]
        for window in windows {
            var entry = seen[window.id] ?? (first: now, away: nil)
            if window.frame.insetBy(dx: -60, dy: -60).contains(pointer) { entry.away = nil }
            else if entry.away == nil { entry.away = now }
            next[window.id] = entry
            if let away = entry.away, now.timeIntervalSince(away) >= delay {
                stuck[window.owner] = min(stuck[window.owner] ?? entry.first, entry.first)
            }
        }
        seen = next
        return stuck.map { StuckTooltip(owner: $0.key, since: $0.value) }.sorted { $0.since < $1.since }
    }
}
