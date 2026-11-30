// Prototype 1 bis : ce qui est réellement affiché dans la barre, par test de position (lecture seule).
import AppKit
import ApplicationServices

func ax(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func frame(_ e: AXUIElement) -> CGRect {
    var p = CGPoint.zero, s = CGSize.zero
    if let v = ax(e, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
    if let v = ax(e, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &s) }
    return CGRect(origin: p, size: s)
}
func line(_ e: AXUIElement) -> String {
    var pid: pid_t = 0
    AXUIElementGetPid(e, &pid)
    let f = frame(e)
    let who = NSRunningApplication(processIdentifier: pid)?.localizedName ?? "pid \(pid)"
    let texts = ["AXRole", "AXIdentifier", "AXDescription", "AXTitle", "AXHelp"]
        .compactMap { k in (ax(e, k) as? String).flatMap { $0.isEmpty ? nil : "\(k.dropFirst(2))=\($0)" } }
    return "\(who) x=\(Int(f.minX)) l=\(Int(f.width)) \(texts.joined(separator: " "))"
}

let system = AXUIElementCreateSystemWide()
var seen = Set<String>()
print("== Éléments sous le pointeur virtuel (y=15), de x=1850 à 3440")
for x in stride(from: 1850, to: 3440, by: 6) {
    var e: AXUIElement?
    guard AXUIElementCopyElementAtPosition(system, Float(x), 15, &e) == .success, let el = e else { continue }
    let s = line(el)
    if seen.insert(s).inserted { print(" @\(x)  \(s)") }
}

func dump(_ e: AXUIElement, _ depth: Int) {
    if depth > 4 { return }
    print(String(repeating: "  ", count: depth), line(e))
    for k in (ax(e, kAXChildrenAttribute) as? [AXUIElement] ?? []).prefix(60) { dump(k, depth + 1) }
}
print("== Arbre de MenuBarAgent")
for a in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent") {
    let root = AXUIElementCreateApplication(a.processIdentifier)
    for k in ax(root, kAXChildrenAttribute) as? [AXUIElement] ?? [] { dump(k, 1) }
}
