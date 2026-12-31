import AppKit
import ApplicationServices
import mSCREENSCore
import SwiftUI

/// Fenêtres des autres applications, par l'API d'accessibilité (coordonnées Quartz, comme les écrans).
enum Windows {
    private static func value(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
        var v: CFTypeRef?
        return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
    }

    private static func element(_ ref: CFTypeRef?) -> AXUIElement? {
        guard let ref, CFGetTypeID(ref) == AXUIElementGetTypeID() else { return nil }
        return (ref as! AXUIElement)
    }

    static func frame(_ window: AXUIElement) -> CGRect? {
        var origin = CGPoint.zero, size = CGSize.zero
        guard let p = value(window, kAXPositionAttribute), let s = value(window, kAXSizeAttribute),
              AXValueGetValue(p as! AXValue, .cgPoint, &origin), AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    /// Position, taille, puis position : une appli peut borner la taille d'après l'écran de départ.
    static func setFrame(_ window: AXUIElement, _ frame: CGRect) {
        var origin = frame.origin, size = frame.size
        guard let p = AXValueCreate(.cgPoint, &origin), let s = AXValueCreate(.cgSize, &size) else { return }
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, p)
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, s)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, p)
    }

    static func under(_ point: CGPoint) -> AXUIElement? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.3)
        var found: AXUIElement?
        guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &found) == .success, let found else { return nil }
        if value(found, kAXRoleAttribute) as? String == kAXWindowRole { return found }
        return element(value(found, kAXWindowAttribute))
    }

    private static func application(_ pid: pid_t) -> AXUIElement {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.5)
        return app
    }

    static func focused() -> AXUIElement? {
        guard let front = NSWorkspace.shared.frontmostApplication else { return nil }
        return element(value(application(front.processIdentifier), kAXFocusedWindowAttribute))
    }

    /// Première fenêtre ordinaire d'une application.
    static func first(of pid: pid_t) -> AXUIElement? {
        let windows = value(application(pid), kAXWindowsAttribute) as? [AXUIElement] ?? []
        return windows.first { value($0, kAXSubroleAttribute) as? String == kAXStandardWindowSubrole }
    }

    /// Surface utile de chaque écran (hors barre de menus et Dock), par identifiant.
    @MainActor
    static func areas() -> [String: CGRect] {
        guard let primary = NSScreen.screens.first?.frame.height else { return [:] }
        return Dictionary(NSScreen.screens.map { screen in
            let v = screen.visibleFrame
            return (Displays.uuid(Displays.number(screen)), CGRect(x: v.minX, y: primary - v.maxY, width: v.width, height: v.height))
        }, uniquingKeysWith: { a, _ in a })
    }

    /// Position du pointeur en coordonnées Quartz.
    @MainActor
    static var pointer: CGPoint {
        let mouse = NSEvent.mouseLocation
        return CGPoint(x: mouse.x, y: (NSScreen.screens.first?.frame.height ?? 0) - mouse.y)
    }
}

/// Zones affichées sur l'écran pendant un glissement avec ⇧ : aplats mats, la zone visée en bleu.
@MainActor
final class SnapOverlay {
    private var panel: NSPanel?

    func show(_ zones: [CGRect], in area: CGRect, selected: Int?) {
        guard let primary = NSScreen.screens.first?.frame.height else { return }
        let panel = self.panel ?? {
            let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.level = .floating
            panel.ignoresMouseEvents = true
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            panel.isReleasedWhenClosed = false
            self.panel = panel
            return panel
        }()
        let local = zones.map { $0.offsetBy(dx: -area.minX, dy: -area.minY) }
        panel.contentView = NSHostingView(rootView: ZonesOverlayView(zones: local, selected: selected))
        panel.setFrame(NSRect(x: area.minX, y: primary - area.maxY, width: area.width, height: area.height), display: true)
        panel.orderFrontRegardless()
    }

    func hide() { panel?.orderOut(nil) }
}

struct ZonesOverlayView: View {
    var zones: [CGRect]
    var selected: Int?

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(zones.enumerated()), id: \.offset) { index, zone in
                let on = index == selected
                RoundedRectangle(cornerRadius: 12).fill(on ? Theme.accent.opacity(0.28) : Theme.card.opacity(0.35))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.accent, lineWidth: on ? 3 : 1.5))
                    .frame(width: max(zone.width - 12, 0), height: max(zone.height - 12, 0))
                    .offset(x: zone.minX + 6, y: zone.minY + 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
