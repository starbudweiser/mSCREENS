// Prototype 3 : modes, HiDPI, rotation et écrans virtuels. Ne change rien à l'affichage.
// « --virtual » : crée un écran virtuel 3 secondes (reconfigure l'affichage, à lancer avec accord).
import AppKit

dlopen("/System/Library/PrivateFrameworks/MonitorPanel.framework/MonitorPanel", RTLD_NOW)
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

var ids = [CGDirectDisplayID](repeating: 0, count: 8)
var count: UInt32 = 0
CGGetActiveDisplayList(8, &ids, &count)
for id in ids.prefix(Int(count)) {
    let opts = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
    let modes = CGDisplayCopyAllDisplayModes(id, opts) as? [CGDisplayMode] ?? []
    let hidpi = Set(modes.filter { $0.pixelWidth > $0.width }.map { "\($0.width)×\($0.height)" })
    print("== Écran \(id) : \(CGDisplayPixelsWide(id))×\(CGDisplayPixelsHigh(id)), rotation \(CGDisplayRotation(id))°")
    print("  modes : \(modes.count), dont HiDPI : \(hidpi.sorted().joined(separator: ", "))")
    print("  fréquences au format actuel :", Set(modes.filter { $0.width == CGDisplayPixelsWide(id) && $0.height == CGDisplayPixelsHigh(id) }.map { Int($0.refreshRate.rounded()) }).sorted())
    var r = [CGGammaValue](repeating: 0, count: 256), g = r, b = r
    var n: UInt32 = 0
    print("  table gamma lisible :", CGGetDisplayTransferByTable(id, 256, &r, &g, &b, &n) == .success, "(\(n) points)")
}

print("== Rotation (MonitorPanel)")
if let cls = NSClassFromString("MPDisplayMgr") as? NSObject.Type {
    let mgr = cls.init()
    for d in mgr.value(forKey: "displays") as? [NSObject] ?? [] {
        let name = d.value(forKey: "displayName") ?? "?"
        let can = d.responds(to: NSSelectorFromString("canChangeOrientation")) ? "\(d.value(forKey: "canChangeOrientation") ?? "?")" : "sélecteur absent"
        let orientation = d.responds(to: NSSelectorFromString("orientation")) ? "\(d.value(forKey: "orientation") ?? "?")" : "?"
        print("  \(name) : orientation \(orientation), modifiable \(can), setOrientation: \(d.responds(to: NSSelectorFromString("setOrientation:")))")
    }
} else { print("  MPDisplayMgr absent") }

print("== Écrans virtuels")
for c in ["CGVirtualDisplay", "CGVirtualDisplayDescriptor", "CGVirtualDisplaySettings", "CGVirtualDisplayMode"] {
    print("  \(c) :", NSClassFromString(c) != nil)
}
