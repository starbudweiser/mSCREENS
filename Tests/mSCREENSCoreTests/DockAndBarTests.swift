import Foundation
import Testing
@testable import mSCREENSCore

private let wide = DisplayInfo(id: "W", name: "Large", x: 0, y: 0, width: 3440, height: 1440, isMain: true)
private let tall = DisplayInfo(id: "P", name: "Portrait", x: 3440, y: -240, width: 1080, height: 1920)
private let below = DisplayInfo(id: "B", name: "Dessous", x: 3440, y: 1680, width: 1080, height: 600)

@Suite struct DockTests {
    @Test func holdsThePointerOffTheEdgeOfOtherScreens() {
        let screens = [wide, tall]
        #expect(DockLock.clamp(CGPoint(x: 4000, y: 1679), displays: screens, keep: "W", edge: .bottom)
                == CGPoint(x: 4000, y: 1677))
        #expect(DockLock.clamp(CGPoint(x: 4000, y: 1600), displays: screens, keep: "W", edge: .bottom) == nil)
        // L'écran qui garde le Dock reste libre.
        #expect(DockLock.clamp(CGPoint(x: 100, y: 1439), displays: screens, keep: "W", edge: .bottom) == nil)
        // Un écran en dessous prolonge le passage.
        #expect(DockLock.clamp(CGPoint(x: 4000, y: 1679), displays: screens + [below], keep: "W", edge: .bottom) == nil)
        #expect(DockLock.clamp(CGPoint(x: 4519, y: 100), displays: screens, keep: "W", edge: .right)
                == CGPoint(x: 4517, y: 100))
        // Bord commun avec le large : pas de retenue.
        #expect(DockLock.clamp(CGPoint(x: 3440, y: 100), displays: screens, keep: "W", edge: .left) == nil)
    }
}

@Suite struct ScreenNameTests {
    @Test func referencesAreDroppedFromScreenNames() {
        #expect(ScreenName.short("BenQ PD3420Q") == "BenQ")
        #expect(ScreenName.short("Legion 24-15") == "Legion")
        #expect(ScreenName.short("Built-in Retina Display") == "Built-in Retina Display")
        #expect(ScreenName.short("Studio Display") == "Studio Display")
    }
}

@Suite struct HiddenIconTests {
    private func icon(_ owner: Int32, _ x: Double) -> BarIcon { BarIcon(owner: owner, x: x, width: 36) }

    @Test func stackedIconsAreHidden() {
        let bar = [icon(1, 100), icon(2, 102), icon(3, 104), icon(4, 200), icon(5, 240)]
        #expect(HiddenIcons.visible(bar).map(\.owner) == [4, 5])
        // Un léger chevauchement ne masque pas.
        #expect(HiddenIcons.visible([icon(1, 0), icon(2, 30)]).count == 2)
    }

    @Test func countsWhatTheBestBarOfAScreenDoesNotShow() {
        let main = [icon(1, 0), icon(2, 100), icon(2, 140), icon(3, 200), icon(4, 300)]
        let crowded = [icon(2, 10), icon(3, 11), icon(1, 100)]
        let poorer = [icon(1, 10)]
        #expect(HiddenIcons.hidden(screen: [poorer, crowded], all: [main, crowded, poorer]) == [2: 2, 3: 1, 4: 1])
        #expect(HiddenIcons.hidden(screen: [main], all: [main, crowded]) == [:])
        #expect(HiddenIcons.hidden(screen: [], all: [main]) == [:])
    }
}

@Suite struct TooltipTests {
    private let tip = TooltipWindow(id: 7, owner: 42, frame: CGRect(x: 2322, y: 41, width: 160, height: 24))
    private func at(_ s: TimeInterval) -> Date { Date(timeIntervalSince1970: 1000 + s) }

    @Test func stuckOnlyAfterTheDelayWithThePointerAway() {
        var tracker = TooltipTracker(delay: 8)
        let near = CGPoint(x: 2350, y: 15), far = CGPoint(x: 100, y: 900)
        #expect(tracker.update([tip], pointer: near, now: at(0)).isEmpty)
        #expect(tracker.update([tip], pointer: near, now: at(20)).isEmpty)
        #expect(tracker.update([tip], pointer: far, now: at(21)).isEmpty)
        #expect(tracker.update([tip], pointer: far, now: at(28)).isEmpty)
        #expect(tracker.update([tip], pointer: far, now: at(29)) == [StuckTooltip(owner: 42, since: at(0))])
        #expect(tracker.update([], pointer: far, now: at(30)).isEmpty)
        // Réapparue : le délai repart.
        #expect(tracker.update([tip], pointer: far, now: at(31)).isEmpty)
    }
}
