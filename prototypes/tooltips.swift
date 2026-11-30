// Prototype 6 : liste les fenêtres de niveau info-bulle encore affichées (lecture seule).
import AppKit

let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
var count = 0
for w in windows {
    let layer = w[kCGWindowLayer as String] as? Int ?? 0
    let r = CGRect(dictionaryRepresentation: w[kCGWindowBounds as String] as! CFDictionary) ?? .zero
    guard (100..<1000).contains(layer), r.height < 60 else { continue }
    count += 1
    print("\(w[kCGWindowOwnerName as String] ?? "?") x=\(Int(r.minX)) y=\(Int(r.minY)) l=\(Int(r.width))")
}
let mouse = CGEvent(source: nil)?.location ?? .zero
print("\(count) info-bulle(s) ; curseur à x=\(Int(mouse.x)) y=\(Int(mouse.y))")
