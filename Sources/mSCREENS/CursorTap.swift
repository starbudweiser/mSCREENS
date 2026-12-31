import AppKit
import mSCREENSCore

/// Écran qui garde le Dock.
struct DockGuard: Sendable {
    var keep: String
    var edge: DockEdge
    var allowOption: Bool
}

/// Suit les déplacements du curseur sur un fil dédié et le replace au passage d'un écran à l'autre. Aucune autre
/// information n'est lue. Si macOS coupe l'interception parce qu'elle ne répond plus, elle reste coupée.
final class CursorTap: @unchecked Sendable {
    private let lock = NSLock()
    private var router = CursorRouter()
    private var guardian: DockGuard?
    private var last: CGPoint?
    private var tap: CFMachPort?
    private var loop: CFRunLoop?

    var running: Bool { lock.withLock { tap != nil } }

    func configure(settings: PointerSettings, displays: [DisplayInfo], tops: [String: Double], dock: DockGuard? = nil) {
        lock.withLock {
            router = CursorRouter(settings: settings, displays: displays, tops: tops)
            guardian = dock
            last = nil
        }
    }

    /// Faux si macOS refuse l'interception (accès au Mac manquant, ou limité à certaines apps).
    @discardableResult
    func start() -> Bool {
        if running { return true }
        if SystemAccess.state == .partial { return false }      // macOS 27.3 : l'écoute démarrerait sans rien recevoir
        let types: [CGEventType] = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        let mask = types.reduce(CGEventMask(0)) { $0 | 1 << $1.rawValue }
        let callback: CGEventTapCallBack = { _, type, event, info in
            Unmanaged<CursorTap>.fromOpaque(info!).takeUnretainedValue().handle(type, event)
            return Unmanaged.passUnretained(event)
        }
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                          eventsOfInterest: mask, callback: callback,
                                          userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }
        lock.withLock { self.tap = tap; last = nil }
        let thread = Thread { [self] in
            guard let source = CFMachPortCreateRunLoopSource(nil, tap, 0) else { return }
            let current = CFRunLoopGetCurrent()!
            lock.withLock { loop = current }
            CFRunLoopAddSource(current, source, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
            CFRunLoopRun()
        }
        thread.name = "mSCREENS.cursor"
        thread.qualityOfService = .userInteractive
        thread.start()
        return true
    }

    func stop() {
        let (tap, loop) = lock.withLock { () -> (CFMachPort?, CFRunLoop?) in
            defer { self.tap = nil; self.loop = nil; last = nil }
            return (self.tap, self.loop)
        }
        guard let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        CFMachPortInvalidate(tap)
        if let loop { CFRunLoopStop(loop) }
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { stop(); return }
        let dx = event.getDoubleValueField(.mouseEventDeltaX), dy = event.getDoubleValueField(.mouseEventDeltaY)
        let option = event.flags.contains(.maskAlternate)
        let forced = lock.withLock { () -> CGPoint? in
            // Un autre programme a pu déplacer le curseur : une position mémorisée trop loin est oubliée.
            let before = CGPoint(x: event.location.x - dx, y: event.location.y - dy)
            let from = last.map { hypot($0.x - before.x, $0.y - before.y) < 500 ? $0 : before } ?? before
            var forced = router.move(from: from, dx: dx, dy: dy, dragging: type != .mouseMoved)
            if let dock = guardian, !(dock.allowOption && option),
               let held = DockLock.clamp(forced ?? event.location, displays: router.displays, keep: dock.keep, edge: dock.edge) {
                forced = held
            }
            last = forced ?? event.location
            return forced
        }
        guard let forced else { return }
        event.location = forced
        CGWarpMouseCursorPosition(forced)
        // Sans cela, macOS fige le curseur un quart de seconde après un déplacement imposé.
        CGAssociateMouseAndMouseCursorPosition(1)
    }
}
