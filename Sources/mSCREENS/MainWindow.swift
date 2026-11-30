import AppKit
import SwiftUI

/// Fenêtre principale : sans barre de titre visible, boutons de la fenêtre sur la barre du haut de la maquette,
/// lancement centré sur l'écran du pointeur.
@MainActor
final class MainWindow: NSObject, NSWindowDelegate {
    let window: NSWindow
    var shouldClose: () -> Void = {}

    init(model: AppModel, size wanted: NSSize = M.window) {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        let area = screen?.visibleFrame ?? NSRect(origin: .zero, size: wanted)
        let size = NSSize(width: min(wanted.width, area.width), height: min(wanted.height, area.height))
        window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        super.init()
        window.title = "mSCREENS"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.toolbar = NSToolbar(identifier: "main") // barre vide : agrandit la zone du titre
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .none
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 1040, height: 640)
        window.backgroundColor = Theme.bgNS
        let host = NSHostingController(rootView: MainView(model: model))
        host.sizingOptions = []
        window.contentViewController = host
        window.setContentSize(size)
        window.setFrameOrigin(NSPoint(x: area.midX - window.frame.width / 2, y: area.midY - window.frame.height / 2))
        window.delegate = self
        positionLights()
    }

    /// Cale les trois boutons sur l'axe de la barre du haut (maquette : à 16 pt du bord, centrés dans 49 pt). Le système les replace à chaque mise en page.
    func positionLights() {
        let buttons = [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton].compactMap { window.standardWindowButton($0) }
        guard buttons.count == 3, let host = buttons[0].superview else { return }
        let y = host.convert(NSPoint(x: 0, y: window.frame.height - (M.bar - 1) / 2), from: nil).y
        for (index, button) in buttons.enumerated() {
            let origin = NSPoint(x: 16 + CGFloat(index) * 20, y: y - button.frame.height / 2)
            if button.frame.origin != origin { button.setFrameOrigin(origin) }
        }
    }

    private func repositionLater() { DispatchQueue.main.async { [weak self] in self?.positionLights() } }
    func windowDidBecomeKey(_ notification: Notification) { repositionLater() }
    func windowDidResize(_ notification: Notification) { repositionLater() }
    func windowDidExitFullScreen(_ notification: Notification) { repositionLater() }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        shouldClose()
        return true
    }
}
