import Foundation

public enum QuickAlignment: String, CaseIterable, Sendable {
    /// Centres à la même hauteur : le meilleur décalage unique entre deux écrans de tailles réelles différentes.
    case center, bottom, top, swapSides
}

public enum Geometry {
    /// Déplace les écrans secondaires par rapport à l'écran principal.
    public static func align(_ displays: [DisplayInfo], _ mode: QuickAlignment) -> [DisplayInfo] {
        guard let main = displays.first(where: \.isMain) else { return displays }
        return displays.map { display in
            guard !display.isMain else { return display }
            var d = display
            switch mode {
            case .top: d.y = main.y
            case .bottom: d.y = main.maxY - d.height
            case .center: d.y = main.y + (main.height - d.height) / 2
            case .swapSides:
                if d.x >= main.maxX { d.x = main.x - d.width } else if d.maxX <= main.x { d.x = main.maxX }
            }
            return d
        }
    }

    /// Fait de `id` l'écran principal : il passe à l'origine, les autres gardent leur position relative.
    public static func setMain(_ displays: [DisplayInfo], id: String) -> [DisplayInfo] {
        guard let target = displays.first(where: { $0.id == id }) else { return displays }
        return displays.map { display in
            var d = display
            d.x -= target.x; d.y -= target.y
            d.isMain = d.id == id
            return d
        }
    }

    /// Après un glissement : colle l'écran déplacé au bord d'un voisin, sans recouvrement (comme le fait macOS).
    /// L'écran principal reste à l'origine.
    public static func snap(_ displays: [DisplayInfo], id: String, toX x: Int, y: Int, magnet: Int = 60) -> [DisplayInfo] {
        guard let index = displays.firstIndex(where: { $0.id == id }) else { return displays }
        var moved = displays[index]
        let others = displays.filter { $0.id != id }
        guard !others.isEmpty else { return displays }

        func clamp(_ v: Int, _ low: Int, _ high: Int) -> Int { min(max(v, low), high) }
        func magnetize(_ v: Int, _ targets: [Int]) -> Int {
            guard let best = targets.min(by: { abs($0 - v) < abs($1 - v) }), abs(best - v) <= magnet else { return v }
            return best
        }
        var candidates: [(x: Int, y: Int)] = []
        for o in others {
            let sideY = magnetize(clamp(y, o.y - moved.height + 1, o.maxY - 1),
                                  [o.y, o.maxY - moved.height, o.y + (o.height - moved.height) / 2])
            candidates.append((o.x - moved.width, sideY))
            candidates.append((o.maxX, sideY))
            let stackX = magnetize(clamp(x, o.x - moved.width + 1, o.maxX - 1),
                                   [o.x, o.maxX - moved.width, o.x + (o.width - moved.width) / 2])
            candidates.append((stackX, o.y - moved.height))
            candidates.append((stackX, o.maxY))
        }
        let free = candidates.filter { c in
            !others.contains { o in c.x < o.maxX && c.x + moved.width > o.x && c.y < o.maxY && c.y + moved.height > o.y }
        }
        func distance(_ c: (x: Int, y: Int)) -> Int { (c.x - x) * (c.x - x) + (c.y - y) * (c.y - y) }
        guard let best = free.min(by: { distance($0) < distance($1) }) else { return displays }
        moved.x = best.x; moved.y = best.y
        var result = displays
        result[index] = moved
        guard let main = result.first(where: \.isMain) else { return result }
        return setMain(result, id: main.id)
    }
}
