import Foundation
import Testing
@testable import mSCREENSCore

@Suite struct DDCTests {
    @Test func requestsMatchTheFramesValidatedOnRealScreens() {
        #expect(DDCProtocol.readRequest(.brightness) == [0x82, 0x01, 0x10, 0x6E ^ 0x82 ^ 0x01 ^ 0x10])
        let write = DDCProtocol.writeRequest(.volume, value: 300)
        #expect(Array(write.dropLast()) == [0x84, 0x03, 0x62, 0x01, 0x2C])
        #expect(write.last == write.dropLast().reduce(0x6E ^ 0x51, ^))
    }

    private func reply(_ body: [UInt8]) -> [UInt8] { body + [body.reduce(0x50, ^)] }

    @Test func replyGivesCurrentAndMaximumAndRejectsBadFrames() {
        let good = reply([0x6E, 0x88, 0x02, 0x00, 0x10, 0x00, 0x00, 0x64, 0x00, 0x2A])
        #expect(DDCProtocol.parseReply(good, code: .brightness).map { [$0.current, $0.max] } == [42, 100])
        #expect(DDCProtocol.parseReply(good, code: .contrast) == nil)
        var broken = good; broken[10] ^= 1
        #expect(DDCProtocol.parseReply(broken, code: .brightness) == nil)
        #expect(DDCProtocol.parseReply([UInt8](repeating: 0, count: 11), code: .brightness) == nil)
    }

    @Test func capabilityFragmentsAreReadByOffset() {
        let text = Array("vcp(10".utf8)
        let frame = reply([0x6E, UInt8(0x80 | (text.count + 3)), 0xE3, 0, 32] + text) + [0, 0]
        #expect(DDCProtocol.parseCapabilities(frame, offset: 32) == text)
        #expect(DDCProtocol.parseCapabilities(frame, offset: 0) == nil)
    }

    @Test func inputsComeFromTheCapabilityString() {
        let text = "(prot(monitor)vcp(02 10 14(05 08) 60(0F 11 13) 62 D6(01 04))mccs_ver(2.2))"
        #expect(DDCProtocol.supportedValues(of: .input, in: text) == [15, 17, 19])
        #expect(DDCProtocol.supportedValues(of: .input, in: "vcp(021060(1112)62)") == [17, 18])
        #expect(DDCProtocol.supportedValues(of: .volume, in: text).isEmpty)
        #expect(DDCProtocol.supportedValues(of: .input, in: "rien").isEmpty)
        #expect(DDCProtocol.inputNames([15, 17, 19]) == [15: "DisplayPort", 17: "HDMI", 19: "USB-C"])
        #expect(DDCProtocol.inputNames([17, 18])[18] == "HDMI 2")
        #expect(DDCProtocol.inputNames([15, 19, 19])[19] == "USB-C")
    }

    @Test func channelsAreMatchedByIdentity() {
        var edid = [UInt8](repeating: 0, count: 128)
        for i in 1...6 { edid[i] = 0xFF }
        edid[8] = 0x09; edid[9] = 0xD1; edid[10] = 0x34; edid[11] = 0x12; edid[12] = 7
        #expect(EDIDIdentity(edid) == EDIDIdentity(vendor: 0x09D1, model: 0x1234, serial: 7))
        let a = EDIDIdentity(vendor: 1, model: 2, serial: 3), b = EDIDIdentity(vendor: 1, model: 2, serial: 4)
        #expect(EDIDIdentity.match(screens: [("A", a), ("B", b)], channels: [b, a]) == ["A": 1, "B": 0])
        #expect(EDIDIdentity.match(screens: [("A", a), ("B", a)], channels: [a, nil]) == ["A": 0])
    }
}

@Suite struct ImageTests {
    @Test func percentagesConvertAndKeysMoveByNotches() {
        #expect(Percent.from(raw: 128, max: 255) == 50)
        #expect(Percent.raw(50, max: 255) == 128)
        #expect(Percent.from(raw: 5, max: 0) == 0)
        #expect(Percent.stepped(50, up: true, fine: false) == 56)
        #expect(Percent.stepped(56, up: true, fine: false) == 63)
        #expect(Percent.stepped(56, up: false, fine: false) == 50)
        #expect(Percent.stepped(53, up: false, fine: false) == 50)
        #expect(Percent.stepped(0, up: false, fine: false) == 0)
        #expect(Percent.stepped(100, up: true, fine: true) == 100)
    }

    @Test func softwareDimmingNeverGoesBlack() {
        #expect(Gamma.light(software: nil, dim: 0) == 1)
        #expect(Gamma.light(software: 0, dim: 100) == 0.1)
        #expect(Gamma.light(software: 100, dim: 0) == 1)
        let warm = Gamma.gains(light: 1, warmth: 100)
        #expect(warm.red == 1 && warm.blue < warm.green && warm.green < 1)
        let neutral = Gamma.gains(light: 1, warmth: 0)
        #expect(neutral.red == 1 && neutral.green == 1 && neutral.blue == 1)
    }

    @Test func linkedBrightnessKeepsItsOffsetAfterHittingALimit() {
        let offsets = LinkedBrightness.offsets(["A": 62, "B": 48], reference: "A")
        #expect(offsets == ["A": 0, "B": -14])
        #expect(LinkedBrightness.apply(5, to: "A", screens: ["A", "B"], offsets: offsets) == ["A": 5, "B": 0])
        #expect(LinkedBrightness.apply(50, to: "A", screens: ["A", "B"], offsets: offsets) == ["A": 50, "B": 36])
        #expect(LinkedBrightness.apply(40, to: "B", screens: ["A", "B"], offsets: offsets) == ["A": 54, "B": 40])
    }

    @Test func onlyTheLatestPassedScheduleApplies() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
        }
        let all = Schedule.defaults.map { s in var s = s; s.enabled = true; return s }
        #expect(Schedule.due(all, after: date(30, 20, 59), through: date(30, 21), calendar: calendar)?.kind == .evening)
        #expect(Schedule.due(all, after: date(30, 21), through: date(30, 21, 1), calendar: calendar) == nil)
        // Veille de 20 h au lendemain 10 h : seul le réglage de jour compte.
        #expect(Schedule.due(all, after: date(29, 20), through: date(30, 10), calendar: calendar)?.kind == .day)
        #expect(Schedule.due(Schedule.defaults, after: date(29, 20), through: date(30, 10), calendar: calendar) == nil)
    }

    @Test func profilesSavedBeforeImageSettingsStillLoad() throws {
        let old = #"[{"id":"7B6E9E0A-2C3B-4E0B-9C55-0A1B2C3D4E5F","name":"Bureau","arrangement":{"placements":[],"mainID":""},"automatic":false}]"#
        let profiles = try JSONDecoder().decode([Profile].self, from: Data(old.utf8))
        #expect(profiles.first?.image == nil)
    }
}
