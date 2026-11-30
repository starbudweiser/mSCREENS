// Prototype 9 : changements d'affichage, chacun avec retour automatique. VISIBLE À L'ÉCRAN : à lancer avec accord.
// Usage : affichage mode | rotation | virtuel | extinction | rendre
// L'écran visé est le premier écran non principal. « rendre » remet l'orientation et rallume l'écran mémorisés.
import AppKit

let args = CommandLine.arguments
let action = args.count > 1 ? args[1] : ""
let memory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("mscreens-affichage.txt")
setbuf(stdout, nil)

func screens() -> [CGDirectDisplayID] {
    var ids = [CGDirectDisplayID](repeating: 0, count: 16); var n: UInt32 = 0
    CGGetActiveDisplayList(16, &ids, &n)
    return Array(ids.prefix(Int(n)))
}
func describe() -> String {
    screens().map { id in
        let m = CGDisplayCopyDisplayMode(id)!, b = CGDisplayBounds(id)
        return "\(id) \(m.width)×\(m.height) px \(m.pixelWidth)×\(m.pixelHeight) \(Int(m.refreshRate.rounded())) Hz rot \(Int(CGDisplayRotation(id))) @\(Int(b.minX)),\(Int(b.minY))"
    }.joined(separator: " | ")
}
func wait(_ s: Double) { RunLoop.current.run(until: Date().addingTimeInterval(s)) }
let target = screens().first { CGDisplayIsMain($0) == 0 } ?? 0

// Orientation (MonitorPanel, privé)
_ = dlopen("/System/Library/PrivateFrameworks/MonitorPanel.framework/MonitorPanel", RTLD_NOW)
func panel(_ id: CGDirectDisplayID) -> NSObject? {
    guard let cls = NSClassFromString("MPDisplayMgr") as? NSObject.Type else { return nil }
    let manager = cls.init()
    return (manager.value(forKey: "displays") as? [NSObject])?.first { ($0.value(forKey: "displayID") as? NSNumber)?.uint32Value == id }
}
func rotate(_ display: NSObject, _ degrees: Int32) {
    let selector = NSSelectorFromString("setOrientation:")
    typealias Fn = @convention(c) (AnyObject, Selector, Int32) -> Void
    unsafeBitCast(display.method(for: selector), to: Fn.self)(display, selector, degrees)
}

// Activation d'un écran (SkyLight, privé)
let sky = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
typealias EnableFn = @convention(c) (CGDisplayConfigRef, CGDirectDisplayID, Bool) -> Int32
let enable = dlsym(sky, "SLSConfigureDisplayEnabled").map { unsafeBitCast($0, to: EnableFn.self) }
func setEnabled(_ id: CGDirectDisplayID, _ on: Bool) -> Bool {
    var config: CGDisplayConfigRef?
    guard let enable, CGBeginDisplayConfiguration(&config) == .success, let config else { return false }
    let result = enable(config, id, on)
    guard result == 0 else { CGCancelDisplayConfiguration(config); return false }
    return CGCompleteDisplayConfiguration(config, .forSession) == .success
}

_ = NSApplication.shared
NSApp.setActivationPolicy(.prohibited)
print("avant :", describe())

switch action {
case "mode":
    let all = CGDisplayCopyAllDisplayModes(target, nil) as! [CGDisplayMode]
    let current = CGDisplayCopyDisplayMode(target)!
    guard let other = all.first(where: { $0.isUsableForDesktopGUI() && $0.width == current.width * 5 / 6 && $0.height == current.height * 5 / 6 }) else {
        print("aucun mode d'essai"); exit(1)
    }
    var config: CGDisplayConfigRef?
    CGBeginDisplayConfiguration(&config)
    CGConfigureDisplayWithDisplayMode(config, target, other, nil)
    // « pour l'appli seulement » : macOS revient seul si le programme s'arrête.
    print("appliqué :", CGCompleteDisplayConfiguration(config, .forAppOnly) == .success)
    wait(5); print("pendant :", describe())
    CGRestorePermanentDisplayConfiguration()
case "rotation":
    guard let display = panel(target), let before = (display.value(forKey: "orientation") as? NSNumber)?.int32Value else { print("MPDisplay introuvable"); exit(1) }
    try? "\(target) \(before)".write(to: memory, atomically: true, encoding: .utf8)
    let wanted = (before + 180) % 360
    print("orientation \(before) → \(wanted)")
    rotate(display, wanted); wait(6); print("pendant :", describe())
    rotate(panel(target) ?? display, before)
case "virtuel":
    typealias InitMode = @convention(c) (AnyObject, Selector, UInt32, UInt32, Double) -> Unmanaged<AnyObject>
    guard let dClass = NSClassFromString("CGVirtualDisplayDescriptor") as? NSObject.Type,
          let sClass = NSClassFromString("CGVirtualDisplaySettings") as? NSObject.Type,
          let mClass = NSClassFromString("CGVirtualDisplayMode"), let vClass = NSClassFromString("CGVirtualDisplay") else { print("classes absentes"); exit(1) }
    let descriptor = dClass.init()
    descriptor.setValue("mSCREENS essai", forKey: "name")
    descriptor.setValue(5504, forKey: "maxPixelsWide"); descriptor.setValue(2304, forKey: "maxPixelsHigh")
    descriptor.setValue(NSValue(size: NSSize(width: 800, height: 335)), forKey: "sizeInMillimeters")
    descriptor.setValue(0x1234, forKey: "productID"); descriptor.setValue(0x3456, forKey: "vendorID"); descriptor.setValue(1, forKey: "serialNum")
    descriptor.setValue(DispatchQueue.main, forKey: "queue")
    let msg = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "objc_msgSend")!
    let initMode = unsafeBitCast(msg, to: InitMode.self)
    let allocSel = NSSelectorFromString("alloc")
    let modeRaw = (mClass as AnyObject).perform(allocSel)!.takeUnretainedValue()
    let mode = initMode(modeRaw, NSSelectorFromString("initWithWidth:height:refreshRate:"), 2752, 1152, 60).takeRetainedValue()
    let raw = (vClass as AnyObject).perform(allocSel)!.takeUnretainedValue()
    guard let virtual = raw.perform(NSSelectorFromString("initWithDescriptor:"), with: descriptor)?.takeRetainedValue() as? NSObject else { print("création refusée"); exit(1) }
    let settings = sClass.init()
    settings.setValue(1, forKey: "hiDPI"); settings.setValue([mode], forKey: "modes")
    let applied = virtual.perform(NSSelectorFromString("applySettings:"), with: settings) != nil
    let id = (virtual.value(forKey: "displayID") as? NSNumber)?.uint32Value ?? 0
    wait(3)
    print("créé \(id), réglages \(applied) :", describe())
    // Miroir HiDPI : l'écran principal recopie l'écran virtuel.
    let main = CGMainDisplayID()
    var config: CGDisplayConfigRef?
    CGBeginDisplayConfiguration(&config)
    let mirrored = CGConfigureDisplayMirrorOfDisplay(config, main, id) == .success
    print("miroir :", mirrored, CGCompleteDisplayConfiguration(config, .forAppOnly) == .success)
    wait(6); print("pendant :", describe())
    CGRestorePermanentDisplayConfiguration()
    wait(1)
    // La fin du programme détruit l'écran virtuel.
case "extinction":
    try? "\(target) -1".write(to: memory, atomically: true, encoding: .utf8)
    print("extinction :", setEnabled(target, false))
    wait(6); print("pendant :", describe())
    print("rallumage :", setEnabled(target, true))
case "rendre":
    let parts = (try? String(contentsOf: memory, encoding: .utf8))?.split(separator: " ") ?? []
    if parts.count == 2, let id = UInt32(parts[0]), let value = Int32(parts[1]) {
        if value < 0 { if !screens().contains(id) { print("rallumage :", setEnabled(id, true)) } }
        else if let display = panel(id), (display.value(forKey: "orientation") as? NSNumber)?.int32Value != value { rotate(display, value); print("orientation rendue") }
    }
    CGRestorePermanentDisplayConfiguration()
default:
    print("actions : mode, rotation, virtuel, extinction, rendre")
    exit(0)
}
wait(5)
print("après :", describe())
