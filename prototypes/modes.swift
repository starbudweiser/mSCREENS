// Prototype 8 : modes utilisables et fonctions privées disponibles (lecture seule, rien n'est modifié).
import AppKit

var ids = [CGDirectDisplayID](repeating: 0, count: 8); var n: UInt32 = 0
CGGetActiveDisplayList(8, &ids, &n)
for id in ids.prefix(Int(n)) {
    let current = CGDisplayCopyDisplayMode(id)!
    let all = CGDisplayCopyAllDisplayModes(id, [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as! [CGDisplayMode]
    let usable = all.filter { $0.isUsableForDesktopGUI() }
    print("== \(id) rotation \(CGDisplayRotation(id)) courant \(current.width)×\(current.height) (\(current.pixelWidth)×\(current.pixelHeight)) \(current.refreshRate) Hz ; \(usable.count) modes")
    var seen = Set<String>()
    for m in usable.sorted(by: { ($0.width, $0.height, $0.refreshRate) > ($1.width, $1.height, $1.refreshRate) }) {
        let hi = m.pixelWidth > m.width
        let native = m.ioFlags & 0x02000000 != 0
        let key = "\(m.width)x\(m.height) \(hi)"
        if seen.insert(key).inserted {
            let rates = usable.filter { $0.width == m.width && $0.height == m.height && ($0.pixelWidth > $0.width) == hi }.map { Int($0.refreshRate.rounded()) }
            print("  \(m.width)×\(m.height)\(hi ? " HiDPI" : "")\(native ? " natif" : "") : \(Set(rates).sorted(by: >))")
        }
    }
}
let sky = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
let cg = dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_NOW)
for s in ["CGSConfigureDisplayEnabled", "SLSConfigureDisplayEnabled", "SLSGetDisplayList", "CGSGetDisplayList"] {
    print(s, dlsym(sky, s) != nil || dlsym(cg, s) != nil)
}
_ = dlopen("/System/Library/PrivateFrameworks/MonitorPanel.framework/MonitorPanel", RTLD_NOW)
if let c = NSClassFromString("MPDisplay") {
    var count: UInt32 = 0
    if let list = class_copyMethodList(c, &count) {
        let names = (0..<Int(count)).map { NSStringFromSelector(method_getName(list[$0])) }.filter { $0.lowercased().contains("orient") || $0.lowercased().contains("rotat") }
        print("MPDisplay :", names)
    }
}
for name in ["CGVirtualDisplay", "CGVirtualDisplayDescriptor", "CGVirtualDisplaySettings", "CGVirtualDisplayMode"] {
    if let c = NSClassFromString(name) {
        var count: UInt32 = 0
        let list = class_copyPropertyList(c, &count)
        print(name, (0..<Int(count)).map { String(cString: property_getName(list![$0])) })
    } else { print(name, "absent") }
}
