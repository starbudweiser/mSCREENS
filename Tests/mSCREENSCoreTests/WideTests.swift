import Foundation
import Testing
@testable import mSCREENSCore

/// Un large de 3440 × 1440 (340 mm de haut) et un portrait de 1080 × 1920 (530 mm) à sa droite, plus haut de 240 points.
private let wide = DisplayInfo(id: "W", name: "Large", x: 0, y: 0, width: 3440, height: 1440, millimetersWide: 800,
                               millimetersHigh: 340, isMain: true)
private let tall = DisplayInfo(id: "P", name: "Portrait", x: 3440, y: -240, width: 1080, height: 1920, millimetersWide: 290,
                               millimetersHigh: 530)

private func router(_ settings: PointerSettings, tops: [String: Double] = ["W": 0, "P": -95]) -> CursorRouter {
    CursorRouter(settings: settings, displays: [wide, tall], tops: tops)
}

@Suite struct PointerTests {
    @Test func defaultTopsAlignTheMiddleOfTheSharedEdge() {
        let tops = Physical.tops([wide, tall])
        // Milieu du bord commun : y = 720, soit 170 mm sur le large et 265 mm sur le portrait.
        #expect(abs(tops["P"]! - (170 - 265)) < 0.01)
        #expect(Physical.tops([wide, tall], saved: ["P": -40])["P"] == -40)
    }

    @Test func alignmentKeepsTheRealHeight() {
        var r = router(PointerSettings(align: true))
        let target = r.move(from: CGPoint(x: 3438, y: 720), dx: 10, dy: 0)!
        #expect(target.x == 3441)
        // 170 mm sous le haut du large = 265 mm sous celui du portrait = 960 points sous son bord haut.
        #expect(abs(target.y - 720) < 2)
        let top = r.move(from: CGPoint(x: 3438, y: 0), dx: 10, dy: 0)!
        #expect(abs(top.y - (-240 + 95 * 1920 / 530.0)) < 2)
        let back = r.move(from: CGPoint(x: 3441, y: top.y), dx: -10, dy: 0)!
        #expect(back.x == 3438 && abs(back.y) < 2)
    }

    @Test func outsideThePassageSlidesOrBlocks() {
        var blocked = router(PointerSettings(align: true))
        #expect(blocked.move(from: CGPoint(x: 3441, y: -200), dx: -10, dy: 0) == CGPoint(x: 3440, y: -200))
        var slides = router(PointerSettings(align: true, slide: true))
        #expect(slides.move(from: CGPoint(x: 3441, y: -200), dx: -10, dy: 0) == CGPoint(x: 3438, y: 0))
        #expect(slides.move(from: CGPoint(x: 3441, y: 1600), dx: -10, dy: 0) == CGPoint(x: 3438, y: 1439))
    }

    @Test func resistanceHoldsThenLetsThrough() {
        var r = router(PointerSettings(resist: true, threshold: 35))
        let held = CGPoint(x: 3439, y: 700)
        #expect(r.move(from: held, dx: 20, dy: 0) == held)
        #expect(r.move(from: held, dx: 20, dy: 0)?.x == 3441)
        // Retour vers le large : pas de résistance ; glisser une fenêtre non plus.
        #expect(r.move(from: CGPoint(x: 3441, y: 700), dx: -5, dy: 0)?.x == 3438)
        #expect(r.move(from: held, dx: 5, dy: 0, dragging: true)?.x == 3441)
    }

    @Test func untouchedWhenOffOrAwayFromAnEdge() {
        var off = router(PointerSettings())
        #expect(off.move(from: CGPoint(x: 3438, y: 700), dx: 50, dy: 0) == nil)
        var on = router(PointerSettings(align: true))
        #expect(on.move(from: CGPoint(x: 1000, y: 700), dx: 50, dy: 5) == nil)
        #expect(on.move(from: CGPoint(x: 2, y: 700), dx: -50, dy: 0) == nil)
    }
}

@Suite struct ZoneTests {
    private let portrait = CGRect(x: 3440, y: -210, width: 1080, height: 1890)
    private let large = CGRect(x: 0, y: 30, width: 3440, height: 1410)

    @Test func zonesCoverTheAreaWithoutGaps() {
        for layout in ZoneLayout.allCases {
            let zones = layout.zones(in: portrait)
            #expect(zones.count == layout.weights.count)
            let sum = zones.reduce(0) { $0 + $1.width * $1.height }
            #expect(sum == portrait.width * portrait.height)
        }
        #expect(ZoneLayout.twoThirds.zones(in: portrait)[1] == CGRect(x: 3440, y: 1050, width: 1080, height: 630))
        #expect(ZoneLayout.columns.index(at: CGPoint(x: 1800, y: 500), in: large) == 1)
        #expect(ZoneLayout.columns.index(at: CGPoint(x: 5000, y: 500), in: large) == nil)
    }

    @Test func sendingToAnotherScreenKeepsTheRank() {
        let bottom = ZoneLayout.thirds.zones(in: portrait)[2]
        #expect(Zones.transfer(bottom, from: portrait, layout: .thirds, to: large, layout: .columns)
                == ZoneLayout.columns.zones(in: large)[2])
        let lower = ZoneLayout.halves.zones(in: portrait)[1]
        #expect(Zones.transfer(lower, from: portrait, layout: .halves, to: large, layout: .columns)
                == ZoneLayout.columns.zones(in: large)[2])
        let free = CGRect(x: 0, y: 30, width: 1720, height: 705)
        let moved = Zones.transfer(free, from: large, layout: .columns, to: portrait, layout: .halves)
        #expect(moved == CGRect(x: 3440, y: -210, width: 540, height: 945))
    }
}
