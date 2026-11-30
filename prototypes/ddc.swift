// Prototype 2 : DDC/CI sur Apple Silicon (IOAVService, API privée, comme MonitorControl).
// Sans argument : lecture seule. « --write » : luminosité -2 puis valeur d'origine rétablie.
import Foundation
import IOKit

typealias CreateFn = @convention(c) (CFAllocator?, io_service_t) -> Unmanaged<CFTypeRef>?
typealias RWFn = @convention(c) (CFTypeRef, UInt32, UInt32, UnsafeMutableRawPointer, UInt32) -> IOReturn
typealias EDIDFn = @convention(c) (CFTypeRef, UnsafeMutablePointer<Unmanaged<CFData>?>) -> IOReturn

let iokit = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW)
func sym<T>(_ name: String, _: T.Type) -> T {
    guard let p = dlsym(iokit, name) else { fatalError("symbole absent : \(name)") }
    return unsafeBitCast(p, to: T.self)
}
let create = sym("IOAVServiceCreateWithService", CreateFn.self)
let writeI2C = sym("IOAVServiceWriteI2C", RWFn.self)
let readI2C = sym("IOAVServiceReadI2C", RWFn.self)
let copyEDID = sym("IOAVServiceCopyEDID", EDIDFn.self)

func monitorName(_ s: CFTypeRef) -> String {
    var u: Unmanaged<CFData>?
    guard copyEDID(s, &u) == KERN_SUCCESS, let data = u?.takeRetainedValue() as Data?, data.count >= 128 else { return "EDID illisible" }
    for o in [54, 72, 90, 108] where data[o] == 0 && data[o + 1] == 0 && data[o + 3] == 0xFC {
        return String(decoding: data[(o + 5)..<(o + 18)], as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    return "sans nom"
}

@discardableResult
func send(_ s: CFTypeRef, _ payload: [UInt8]) -> Bool {
    var packet = [UInt8(0x80 | (payload.count + 1)), UInt8(payload.count)] + payload + [0]
    var chk: UInt8 = payload.count == 1 ? 0x6E : 0x6E ^ 0x51
    for b in packet.dropLast() { chk ^= b }
    packet[packet.count - 1] = chk
    var ok = false
    for _ in 0..<2 {
        usleep(10_000)
        ok = packet.withUnsafeMutableBytes { writeI2C(s, 0x37, 0x51, $0.baseAddress!, UInt32($0.count)) } == KERN_SUCCESS
    }
    return ok
}

func read(_ s: CFTypeRef, _ code: UInt8) -> (cur: Int, max: Int)? {
    for _ in 0..<4 {
        guard send(s, [code]) else { usleep(40_000); continue }
        usleep(50_000)
        var r = [UInt8](repeating: 0, count: 11)
        let res = r.withUnsafeMutableBytes { readI2C(s, 0x37, 0, $0.baseAddress!, UInt32($0.count)) }
        var chk: UInt8 = 0x50
        for b in r.dropLast() { chk ^= b }
        if res == KERN_SUCCESS, chk == r[10], r[3] == 0, r[4] == code {
            return (Int(r[8]) << 8 | Int(r[9]), Int(r[6]) << 8 | Int(r[7]))
        }
        usleep(40_000)
    }
    return nil
}

func set(_ s: CFTypeRef, _ code: UInt8, _ value: Int) -> Bool {
    send(s, [code, UInt8(value >> 8), UInt8(value & 255)])
}

var iterator: io_iterator_t = 0
IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("DCPAVServiceProxy"), &iterator)
var found = 0
while case let entry = IOIteratorNext(iterator), entry != 0 {
    defer { IOObjectRelease(entry) }
    let location = IORegistryEntryCreateCFProperty(entry, "Location" as CFString, nil, 0)?.takeRetainedValue() as? String
    guard location == "External", let service = create(nil, entry)?.takeRetainedValue() else { continue }
    found += 1
    print("== Écran externe \(found) : \(monitorName(service))")
    for (code, label) in [(UInt8(0x10), "luminosité"), (0x12, "contraste"), (0x62, "volume"), (0x60, "entrée"), (0x14, "préréglage couleur"), (0xD6, "alimentation")] {
        if let v = read(service, code) { print("  \(label) : \(v.cur) / \(v.max)") }
        else { print("  \(label) : pas de réponse") }
    }
    if CommandLine.arguments.contains("--write"), let before = read(service, 0x10), before.cur >= 2 {
        let sent = set(service, 0x10, before.cur - 2); usleep(300_000)
        let after = read(service, 0x10)
        set(service, 0x10, before.cur); usleep(300_000)
        let restored = read(service, 0x10)
        print("  écriture : envoyée \(sent), \(before.cur) → \(after?.cur ?? -1), rétablie à \(restored?.cur ?? -1)")
    }
}
IOObjectRelease(iterator)
print("Écrans externes trouvés :", found)
