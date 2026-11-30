// Prototype 1 : où macOS croit-il que se trouvent les icônes de barre de menus, et où sont-elles vraiment ?
// Lecture seule : ajoute une icône d'essai quelques secondes, n'active rien, ne clique nulle part.
import AppKit
import ApplicationServices

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

func quartzWindows() -> [[String: Any]] {
    CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
}
func rect(_ w: [String: Any]) -> CGRect {
    CGRect(dictionaryRepresentation: w[kCGWindowBounds as String] as! CFDictionary) ?? .zero
}
func describe(_ r: CGRect) -> String { "x=\(Int(r.minX)) y=\(Int(r.minY)) l=\(Int(r.width)) h=\(Int(r.height))" }

func ax(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func axFrame(_ e: AXUIElement) -> CGRect {
    var p = CGPoint.zero, s = CGSize.zero
    if let v = ax(e, kAXPositionAttribute) { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
    if let v = ax(e, kAXSizeAttribute) { AXValueGetValue(v as! AXValue, .cgSize, &s) }
    return CGRect(origin: p, size: s)
}

let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
item.button?.title = "mS?"

DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
    print("== Écrans (AppKit)")
    for s in NSScreen.screens { print(" ", s.localizedName, describe(s.frame)) }
    print("== Écrans à espaces séparés :", NSScreen.screensHaveSeparateSpaces)

    print("== Icône d'essai vue par son appli (coordonnées AppKit)")
    if let w = item.button?.window {
        print("  fenêtre", describe(w.frame), "écran", w.screen?.localizedName ?? "aucun", "n°", w.windowNumber)
    } else { print("  aucune fenêtre") }

    print("== Fenêtres Quartz de la barre (couches 24 à 26) et de l'essai")
    for w in quartzWindows() {
        let layer = w[kCGWindowLayer as String] as? Int ?? 0
        let pid = w[kCGWindowOwnerPID as String] as? Int32 ?? 0
        if (24...26).contains(layer) || pid == getpid() {
            print("  \(w[kCGWindowOwnerName as String] ?? "?") couche \(layer) \(describe(rect(w)))")
        }
    }

    print("== Info-bulles et fenêtres hautes (couche >= 100)")
    for w in quartzWindows() {
        let layer = w[kCGWindowLayer as String] as? Int ?? 0
        if layer >= 100 && layer < 1000 {
            print("  \(w[kCGWindowOwnerName as String] ?? "?") couche \(layer) n° \(w[kCGWindowNumber as String] ?? 0) \(describe(rect(w)))")
        }
    }

    print("== Accessibilité accordée :", AXIsProcessTrusted())
    if AXIsProcessTrusted() {
        var apps = NSWorkspace.shared.runningApplications
        apps.append(NSRunningApplication.current)
        for a in apps {
            let e = AXUIElementCreateApplication(a.processIdentifier)
            AXUIElementSetMessagingTimeout(e, 0.3)
            guard let bar = ax(e, "AXExtrasMenuBar"),
                  let kids = ax(bar as! AXUIElement, kAXChildrenAttribute) as? [AXUIElement] else { continue }
            for k in kids {
                print("  \(a.localizedName ?? "?") (\(a.processIdentifier)) \(describe(axFrame(k)))")
            }
        }
    }
    NSStatusBar.system.removeStatusItem(item)
    exit(0)
}
app.run()
