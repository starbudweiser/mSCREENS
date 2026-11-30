import CoreGraphics
import Foundation

/// Passage du curseur entre écrans côte à côte : même hauteur réelle de part et d'autre, zones hors passage et
/// résistance à l'entrée d'un écran en portrait. Logique pure, en coordonnées Quartz.
public enum Physical {
    /// Hauteur réelle d'un écran ; 100 points par pouce quand il ne la donne pas.
    public static func height(_ display: DisplayInfo) -> Double {
        display.millimetersHigh > 0 ? display.millimetersHigh : Double(display.height) * 25.4 / 100
    }

    public static func width(_ display: DisplayInfo) -> Double {
        display.millimetersWide > 0 ? display.millimetersWide : Double(display.width) * 25.4 / 100
    }

    /// Haut de chaque écran sur le bureau, en millimètres sous le haut de l'écran principal. `saved` : réglages faits à
    /// la main. Sinon, le milieu du bord commun d'une disposition est tenu pour la même hauteur des deux côtés.
    public static func tops(_ displays: [DisplayInfo], saved: [String: Double] = [:]) -> [String: Double] {
        guard let main = displays.first(where: \.isMain) ?? displays.first else { return [:] }
        var tops = [main.id: 0.0]
        var queue = [main]
        while !queue.isEmpty {
            let a = queue.removeFirst()
            for b in displays where tops[b.id] == nil && (a.maxX == b.x || b.maxX == a.x) {
                let top = max(a.y, b.y), bottom = min(a.maxY, b.maxY)
                guard bottom > top else { continue }
                let middle = Double(top + bottom) / 2
                tops[b.id] = saved[b.id] ?? tops[a.id]! + (middle - Double(a.y)) * height(a) / Double(a.height)
                    - (middle - Double(b.y)) * height(b) / Double(b.height)
                queue.append(b)
            }
        }
        // Écrans empilés ou isolés : leur place dans la disposition, à l'échelle de l'écran principal.
        for d in displays where tops[d.id] == nil {
            tops[d.id] = saved[d.id] ?? Double(d.y - main.y) * height(main) / Double(main.height)
        }
        return tops
    }
}

public struct PointerSettings: Codable, Equatable, Sendable {
    public var align: Bool
    /// Hors passage : le curseur rejoint le bord le plus proche de l'écran voisin.
    public var slide: Bool
    public var resist: Bool
    /// Poussée nécessaire pour entrer dans un écran en portrait, en points.
    public var threshold: Int

    public init(align: Bool = false, slide: Bool = false, resist: Bool = false, threshold: Int = 35) {
        self.align = align; self.slide = slide; self.resist = resist; self.threshold = threshold
    }

    public var isActive: Bool { align || slide || resist }
}

public struct CursorRouter: Sendable {
    public var settings: PointerSettings
    public var displays: [DisplayInfo]
    public var tops: [String: Double]
    private var pushed = 0.0

    public init(settings: PointerSettings = PointerSettings(), displays: [DisplayInfo] = [], tops: [String: Double] = [:]) {
        self.settings = settings; self.displays = displays; self.tops = tops
    }

    /// Position à imposer au curseur parti de `last` avec ce déplacement ; nil : laisser faire macOS.
    /// `dragging` : un bouton est enfoncé, la résistance ne s'applique pas.
    public mutating func move(from last: CGPoint, dx: Double, dy: Double, dragging: Bool = false) -> CGPoint? {
        guard settings.isActive, let a = displays.first(where: { contains($0, last) }) else { pushed = 0; return nil }
        let x = Double(last.x) + dx, y = Double(last.y) + dy
        let right = x >= Double(a.maxX)
        guard right || x < Double(a.x) else {
            // Le curseur s'éloigne du bord : la poussée accumulée est oubliée.
            if x < Double(a.maxX) - 2 && x >= Double(a.x) + 2 { pushed = 0 }
            return nil
        }
        let neighbours = displays.filter { right ? $0.x == a.maxX : $0.maxX == a.x }
        guard !neighbours.isEmpty else { return nil }
        let yOnA = clamp(y, Double(a.y), Double(a.maxY - 1))
        let millimetres = (tops[a.id] ?? 0) + (yOnA - Double(a.y)) * Physical.height(a) / Double(a.height)
        /// Hauteur visée sur `b`, avant tout bornage.
        func target(_ b: DisplayInfo) -> Double {
            settings.align ? Double(b.y) + (millimetres - (tops[b.id] ?? 0)) * Double(b.height) / Physical.height(b) : y
        }
        func miss(_ b: DisplayInfo) -> Double {
            let value = target(b)
            return max(Double(b.y) - value, value - Double(b.maxY - 1), 0)
        }
        let b = neighbours.min { miss($0) < miss($1) }!
        let edge = CGPoint(x: right ? Double(a.maxX - 1) : Double(a.x), y: yOnA)
        if miss(b) > 0 && !settings.slide { return edge }
        if settings.resist && !dragging && b.isPortrait && !a.isPortrait {
            pushed += right ? x - Double(a.maxX - 1) : Double(a.x) - x
            if pushed < Double(settings.threshold) { return edge }
        }
        pushed = 0
        return CGPoint(x: right ? Double(b.x + 1) : Double(b.maxX - 2),
                       y: clamp(target(b), Double(b.y), Double(b.maxY - 1)))
    }

    private func contains(_ d: DisplayInfo, _ p: CGPoint) -> Bool {
        Double(p.x) >= Double(d.x) && Double(p.x) < Double(d.maxX) && Double(p.y) >= Double(d.y) && Double(p.y) < Double(d.maxY)
    }

    private func clamp(_ v: Double, _ low: Double, _ high: Double) -> Double { min(max(v, low), high) }
}
