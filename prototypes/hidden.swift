// Prototype 7 : icônes de barre de menus que des applis possèdent mais que MenuBarAgent ne dessine pas (lecture seule).
import AppKit
import ApplicationServices

func value(_ e: AXUIElement, _ n: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil }
func children(_ e: AXUIElement) -> [AXUIElement] { value(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] }
func frame(_ e: AXUIElement) -> CGRect {
    var o = CGPoint.zero, s = CGSize.zero
    if let v = value(e, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &o) }
    if let v = value(e, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &s) }
    return CGRect(origin: o, size: s)
}
var shown: [(pid: pid_t, frame: CGRect)] = []
for agent in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent") {
    let root = AXUIElementCreateApplication(agent.processIdentifier)
    for w in children(root) { for g in children(w) { for c in children(g) {
        var p: pid_t = 0; AXUIElementGetPid(c, &p)
        if p != agent.processIdentifier { shown.append((p, frame(g))) }
    } } }
}
print("barre : \(shown.count) icônes d'applis dessinées ; x de \(Int(shown.map(\.frame.minX).min() ?? 0)) à \(Int(shown.map(\.frame.maxX).max() ?? 0))")
for agent in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent") {
    for (i, w) in children(AXUIElementCreateApplication(agent.processIdentifier)).enumerated() {
        let f = frame(w)
        var names: [String] = []
        for g in children(w) { for c in children(g) {
            var p: pid_t = 0; AXUIElementGetPid(c, &p)
            let r = frame(g)
            if p != agent.processIdentifier { names.append("\(NSRunningApplication(processIdentifier: p)?.localizedName ?? "?")@\(Int(r.minX))") }
        } }
        print("fenêtre \(i) x=\(Int(f.minX)) y=\(Int(f.minY)) \(Int(f.width))×\(Int(f.height)) : \(names.count) → \(names.prefix(40).joined(separator: ", "))")
    }
}
let start = Date()
var total = 0
for app in NSWorkspace.shared.runningApplications {
    let root = AXUIElementCreateApplication(app.processIdentifier)
    AXUIElementSetMessagingTimeout(root, 0.2)
    guard let bar = value(root, "AXExtrasMenuBar") else { continue }
    let items = children(bar as! AXUIElement)
    guard !items.isEmpty else { continue }
    total += items.count
    let mine = shown.filter { $0.pid == app.processIdentifier }.count
    let places = items.map { let f = frame($0); return "\(Int(f.minX)),\(Int(f.minY)) l\(Int(f.width))" }
    print("\(app.localizedName ?? "?") : \(items.count) possédée(s), \(mine) dessinée(s) [\(places.joined(separator: " | "))]")
}
print("total possédées : \(total) ; durée \(String(format: "%.2f", Date().timeIntervalSince(start))) s")
