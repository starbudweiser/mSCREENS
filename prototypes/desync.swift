// Prototype 4 : détecter les icônes dont l'appli ignore la vraie position, et ce qu'on peut y faire.
// Lecture seule. MenuBarAgent dessine un groupe par icône (position affichée) qui contient le bouton
// de l'appli (position que l'appli croit avoir).
import AppKit
import ApplicationServices

func ax(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func kids(_ e: AXUIElement) -> [AXUIElement] { ax(e, kAXChildrenAttribute) as? [AXUIElement] ?? [] }
func frame(_ e: AXUIElement) -> CGRect {
    var p = CGPoint.zero, s = CGSize.zero
    if let v = ax(e, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
    if let v = ax(e, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &s) }
    return CGRect(origin: p, size: s)
}
func pid(_ e: AXUIElement) -> pid_t { var p: pid_t = 0; AXUIElementGetPid(e, &p); return p }
func settable(_ e: AXUIElement, _ name: String) -> Bool {
    var b: DarwinBoolean = false
    return AXUIElementIsAttributeSettable(e, name as CFString, &b) == .success && b.boolValue
}

var seen = Set<String>()
var total = 0, bad = 0
for agent in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent") {
    for window in kids(AXUIElementCreateApplication(agent.processIdentifier)) {
        for group in kids(window) {
            for child in kids(group) where pid(child) != agent.processIdentifier {
                guard ax(child, "AXRole") as? String == "AXButton" || ax(child, "AXRole") as? String == "AXUnknown" else { continue }
                let shown = frame(group), believed = frame(child)
                let name = NSRunningApplication(processIdentifier: pid(child))?.localizedName ?? "?"
                guard seen.insert("\(name) \(shown.minX)").inserted else { continue }
                total += 1
                let delta = Int(believed.midX - shown.midX)
                if abs(delta) <= 12 { continue }
                bad += 1
                var actions: CFArray?
                AXUIElementCopyActionNames(child, &actions)
                print("\(name) : affichée x=\(Int(shown.midX)), l'appli croit x=\(Int(believed.midX)), écart \(delta) pt")
                print("   position modifiable : bouton \(settable(child, kAXPositionAttribute)), groupe \(settable(group, kAXPositionAttribute)) ; actions \(actions as? [String] ?? [])")
            }
        }
    }
}
print("\(bad) icône(s) désynchronisée(s) sur \(total)")
