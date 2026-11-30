// Prototype 5 : faire bouger la barre resynchronise-t-il les icônes ? Ajoute une icône d'essai à droite des autres,
// l'élargit, la rétrécit, puis la retire. N'active rien. Argument : distance voulue du bord droit (défaut 300).
import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let position = Double(CommandLine.arguments.dropFirst().first ?? "") ?? 300
let name = "mSCREENS.resync"
UserDefaults.standard.set(position, forKey: "NSStatusItem Preferred Position \(name)")
let item = NSStatusBar.system.statusItem(withLength: 24)
item.autosaveName = name
item.button?.title = "·"

func after(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
}
after(1.5) {
    if let w = item.button?.window { print("icône d'essai à x =", Int(w.frame.minX)) }
    item.length = 90
}
after(3) { item.length = 24 }
after(4.5) { NSStatusBar.system.removeStatusItem(item) }
after(6) { exit(0) }
app.run()
