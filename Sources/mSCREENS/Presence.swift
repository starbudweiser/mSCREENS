import AppKit
import SwiftUI

private final class DropPanel: NSPanel {
    var onEscape: () -> Void = {}
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { onEscape() }
}

/// Icône monochrome de la barre de menus : clic gauche, le panneau ; clic droit, le menu. Jamais d'info-bulle ni de
/// `statusItem.menu` (voir Socle, `socleShow`).
@MainActor
final class Presence: NSObject, NSWindowDelegate {
    private let model: AppModel
    private var item: NSStatusItem?
    private var panel: DropPanel?
    private var closedAt = Date.distantPast
    var open: (Page) -> Void = { _ in }
    var about: () -> Void = {}

    init(model: AppModel) { self.model = model }

    /// Ouvre un menu sous l'icône ; sous le curseur quand il n'y a pas d'icône.
    func pop(_ menu: NSMenu) {
        closePanel()
        if let item { item.socleShow(menu) }
        else { menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil) }
    }

    var screenKey: String { item?.button?.window?.screen.map { "\(Displays.number($0))" } ?? "" }

    func apply(_ mode: IconMode) {
        NSApp.setActivationPolicy(mode.showsDock ? .regular : .accessory)
        if mode.showsMenuBar, item == nil {
            let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            status.autosaveName = "mSCREENS.main"
            status.button?.image = Self.icon()
            status.button?.setAccessibilityLabel("mSCREENS")
            status.button?.target = self
            status.button?.action = #selector(clicked)
            status.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
            item = status
        } else if !mode.showsMenuBar, let status = item {
            closePanel()
            NSStatusBar.system.removeStatusItem(status)
            item = nil
        }
    }

    /// Un écran large et un écran en portrait.
    static func icon() -> NSImage {
        let image = NSImage(size: NSSize(width: 19, height: 16), flipped: true) { _ in
            NSColor.black.setStroke()
            for rect in [NSRect(x: 0.8, y: 3.8, width: 10.4, height: 7.4), NSRect(x: 13.2, y: 1.3, width: 5, height: 12.4)] {
                let path = NSBezierPath(roundedRect: rect, xRadius: 1.4, yRadius: 1.4)
                path.lineWidth = 1.4
                path.stroke()
            }
            let foot = NSBezierPath()
            foot.move(to: NSPoint(x: 3, y: 14.2)); foot.line(to: NSPoint(x: 9, y: 14.2))
            foot.lineWidth = 1.4
            foot.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }

    @objc private func clicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            closePanel()
            item?.socleShow(menu())
        } else if panel != nil {
            closePanel()
        } else if Date().timeIntervalSince(closedAt) > 0.25 {
            // Un clic sur l'icône ferme d'abord le panneau par perte du focus : il ne doit pas le rouvrir.
            showPanel()
        }
    }

    private func showPanel() {
        guard let (anchor, screen) = item?.socleAnchor() else { return }
        let view = PanelView(model: model, image: model.image, wide: model.wide, bar: model.bar,
                             open: { [weak self] page in self?.closePanel(); self?.open(page) },
                             about: { [weak self] in self?.closePanel(); self?.about() })
        let host = NSHostingView(rootView: view)
        let size = host.fittingSize
        let panel = DropPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        panel.contentView = host
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.delegate = self
        panel.onEscape = { [weak self] in self?.closePanel() }
        let area = (screen ?? NSScreen.main)?.visibleFrame ?? .zero
        let x = max(area.minX + 8, min(anchor.midX - size.width / 2, area.maxX - size.width - 8))
        panel.setFrameOrigin(NSPoint(x: x, y: max(area.minY + 8, anchor.minY - 4 - size.height)))
        self.panel = panel
        panel.makeKeyAndOrderFront(nil)
    }

    private func closePanel() {
        guard let panel else { return }
        self.panel = nil
        closedAt = Date()
        panel.delegate = nil
        panel.orderOut(nil)
    }

    func windowDidResignKey(_ notification: Notification) { closePanel() }

    private func menu() -> NSMenu {
        let menu = NSMenu()
        func add(_ key: String, _ action: Selector) {
            let entry = NSMenuItem(title: L(key), action: action, keyEquivalent: "")
            entry.target = self
            menu.addItem(entry)
        }
        add("panel.open", #selector(menuOpen))
        add("menus.now", #selector(menuResync))
        add("menu.settings", #selector(menuSettings))
        add("upd.check", #selector(menuUpdates))
        add("about.menu", #selector(menuAbout))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""))
        return menu
    }

    @objc private func menuOpen() { open(.disposition) }
    @objc private func menuResync() { model.resync.run(manual: true) }
    @objc private func menuSettings() { open(.service) }
    @objc private func menuUpdates() { UpdateEngine.shared.checkNow() }
    @objc private func menuAbout() { about() }
}
