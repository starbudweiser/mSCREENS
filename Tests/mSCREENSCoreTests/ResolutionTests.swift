import Foundation
import Testing
@testable import mSCREENSCore

private let native = DisplayModeInfo(width: 1080, height: 1920, refresh: 240, native: true)
private let slower = DisplayModeInfo(width: 1080, height: 1920, refresh: 120)
private let almost = DisplayModeInfo(width: 1080, height: 1920, refresh: 119.88)
private let smaller = DisplayModeInfo(width: 900, height: 1600, refresh: 240)
private let dense = DisplayModeInfo(width: 540, height: 960, pixelWidth: 1080, pixelHeight: 1920, refresh: 240)

@Suite struct ResolutionTests {
    @Test func currentModeComesFirstThenLargestWithoutDuplicates() {
        let rows = Modes.rows([dense, smaller, almost, slower, native], current: smaller)
        #expect(rows.map(\.width) == [900, 1080, 1080, 540])
        #expect(rows[1] == native && rows[2].refresh >= 119.88)
        #expect(dense.hiDPI && !native.hiDPI)
    }

    @Test func profileModesMatchTheClosestRefreshAtTheSameDensity() {
        let wanted = DisplayModeInfo(width: 1080, height: 1920, refresh: 118)
        #expect(Modes.match(wanted, in: [native, slower, smaller])?.refresh == 120)
        #expect(Modes.match(DisplayModeInfo(width: 540, height: 960, refresh: 240), in: [dense]) == nil)
    }

    @Test func aProfileOnlyChangesWhatDiffers() {
        let now = ScreenMode(id: "P", mode: slower, rotation: 90)
        #expect(!ScreenMode(id: "P", mode: almost, rotation: 90).differs(from: now))
        #expect(ScreenMode(id: "P", mode: slower, rotation: 270).differs(from: now))
        #expect(ScreenMode(id: "P", mode: native, rotation: 90).differs(from: now))
    }
}
