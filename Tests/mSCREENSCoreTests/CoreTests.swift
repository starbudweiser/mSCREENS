import Foundation
import Testing
@testable import mSCREENSCore

/// Le poste de référence : BenQ large principal, Legion en portrait à droite.
private let wide = DisplayInfo(id: "A", name: "BenQ", x: 0, y: 0, width: 3440, height: 1440,
                               millimetersWide: 801.6, millimetersHigh: 338.7, isMain: true)
private let tall = DisplayInfo(id: "B", name: "Legion", x: 3440, y: -184, width: 1080, height: 1920,
                               millimetersWide: 288.8, millimetersHigh: 530.1, rotation: 90)

@Suite struct GeometryTests {
    @Test func densityAndOrientation() {
        #expect(wide.pointsPerInch == 109)
        #expect(tall.pointsPerInch == 95)
        #expect(tall.isPortrait && !wide.isPortrait)
    }

    @Test func quickAlignments() {
        #expect(Geometry.align([wide, tall], .top)[1].y == 0)
        #expect(Geometry.align([wide, tall], .bottom)[1].y == -480)
        #expect(Geometry.align([wide, tall], .center)[1].y == -240)
        #expect(Geometry.align([wide, tall], .swapSides)[1].x == -1080)
    }

    @Test func settingMainKeepsRelativePositions() {
        let result = Geometry.setMain([wide, tall], id: "B")
        #expect(result[1].x == 0 && result[1].y == 0 && result[1].isMain)
        #expect(result[0].x == -3440 && result[0].y == 184 && !result[0].isMain)
    }

    @Test func draggedScreenSticksToAnEdge() {
        let result = Geometry.snap([wide, tall], id: "B", toX: 3900, y: 20)
        #expect(result[1].x == 3440)
        #expect(result[1].y == 0) // aimanté au bord haut
    }

    @Test func draggedScreenNeverOverlaps() {
        let result = Geometry.snap([wide, tall], id: "B", toX: 1000, y: 100)
        let b = result[1], a = result[0]
        #expect(!(b.x < a.maxX && b.maxX > a.x && b.y < a.maxY && b.maxY > a.y))
    }

    @Test func draggingMainKeepsItAtOrigin() {
        let result = Geometry.snap([wide, tall], id: "A", toX: 4520, y: -184)
        #expect(result[0].x == 0 && result[0].y == 0)
        #expect(result[1].maxX <= 0)
    }
}

@Suite struct ProfileTests {
    @Test func arrangementRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("mscreens-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = ProfileStore(url: url)
        #expect(store.load().isEmpty)
        let profile = Profile(name: "Bureau", arrangement: Arrangement([wide, tall]), automatic: true)
        try store.save([profile])
        #expect(store.load() == [profile])
    }

    @Test func unreadableFileIsKeptAside() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mscreens-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("profiles.json")
        try Data("{".utf8).write(to: url)
        #expect(ProfileStore(url: url).load().isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).count == 1)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func automaticProfileOnlyWhenScreensMatchAndDiffer() {
        let swapped = Geometry.align([wide, tall], .swapSides)
        let profile = Profile(name: "Gauche", arrangement: Arrangement(swapped), automatic: true)
        #expect(ProfileStore.automatic(in: [profile], for: [wide, tall]) == profile)
        #expect(ProfileStore.automatic(in: [profile], for: swapped) == nil)
        #expect(ProfileStore.automatic(in: [profile], for: [wide]) == nil)
    }
}

@Suite struct ResyncTests {
    @Test func onlyLargeOffsetsCount() {
        let icons = [IconPosition(app: "wCLAUDE", shownMidX: 2072, believedMidX: 3423),
                     IconPosition(app: "hdCLEANER", shownMidX: 2248, believedMidX: 2210)]
        #expect(Resync.desynced(icons).map(\.app) == ["wCLAUDE"])
    }

    @Test func runsOnceAfterAScreenChangeSettles() {
        var trigger = ResyncTrigger(settle: 1, cooldown: 5)
        let steps: [(String, TimeInterval)] = [("A", 0), ("B", 10), ("B", 10.5), ("B", 11), ("B", 20)]
        let runs = steps.map { trigger.shouldRun(activeScreen: $0.0, now: $0.1) }
        #expect(runs == [false, false, false, true, false])
    }

    @Test func respectsCooldown() {
        var trigger = ResyncTrigger(settle: 1, cooldown: 5)
        trigger.force(now: 0)
        let first = trigger.shouldRun(activeScreen: "A", now: 1)
        trigger.force(now: 2)
        let tooSoon = trigger.shouldRun(activeScreen: "A", now: 3)
        let later = trigger.shouldRun(activeScreen: "A", now: 6)
        #expect(first && !tooSoon && later)
    }
}
