import AppKit
import ColorSync
import mSCREENSCore

/// MSCREENS_DEMO=1 : écrans et profils fictifs (captures publiques), rien n'est appliqué au système.
enum Demo {
    static let on = ProcessInfo.processInfo.environment["MSCREENS_DEMO"] == "1"
    static let displays = [
        DisplayInfo(id: "DEMO-STUDIO", name: "Studio Display", x: 0, y: 0, width: 2560, height: 1440,
                    millimetersWide: 600, millimetersHigh: 338, refresh: 60, isMain: true),
        DisplayInfo(id: "DEMO-PORTRAIT", name: "Portrait 27\"", x: 2560, y: -560, width: 1440, height: 2560,
                    millimetersWide: 338, millimetersHigh: 600, refresh: 60, rotation: 90),
    ]
    static let profiles = [
        Profile(name: "Studio", arrangement: Arrangement(displays), automatic: true),
        Profile(name: "Travel", arrangement: Arrangement([displays[0]])),
    ]
}

/// Lecture et disposition des écrans (CoreGraphics).
enum Displays {
    static func current() -> [DisplayInfo] {
        if Demo.on { return Demo.displays }
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &ids, &count) == .success else { return [] }
        return ids.prefix(Int(count)).map { id in
            let frame = CGDisplayBounds(id)
            let size = CGDisplayScreenSize(id)
            return DisplayInfo(id: uuid(id), name: name(id), x: Int(frame.minX), y: Int(frame.minY),
                               width: Int(frame.width), height: Int(frame.height),
                               millimetersWide: size.width, millimetersHigh: size.height,
                               refresh: CGDisplayCopyDisplayMode(id)?.refreshRate ?? 0,
                               rotation: Int(CGDisplayRotation(id)), isMain: CGDisplayIsMain(id) != 0)
        }
        .sorted { ($0.isMain ? 0 : 1, $0.x) < ($1.isMain ? 0 : 1, $1.x) }
    }

    /// Numéro CoreGraphics de chaque écran actif, par identifiant stable.
    static func numbers() -> [String: CGDirectDisplayID] {
        if Demo.on { return [:] }
        var count: UInt32 = 0
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        guard CGGetActiveDisplayList(16, &ids, &count) == .success else { return [:] }
        return Dictionary(ids.prefix(Int(count)).map { (uuid($0), $0) }, uniquingKeysWith: { a, _ in a })
    }

    static func uuid(_ id: CGDirectDisplayID) -> String {
        if let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue(),
           let string = CFUUIDCreateString(nil, uuid) { return string as String }
        return "display-\(id)"
    }

    static func number(_ screen: NSScreen) -> CGDirectDisplayID {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    private static func name(_ id: CGDirectDisplayID) -> String {
        NSScreen.screens.first { number($0) == id }?.localizedName ?? "\(id)"
    }

    /// Applique une disposition. `permanent` : conservée après la fermeture de session.
    @discardableResult
    static func apply(_ arrangement: Arrangement, permanent: Bool) -> Bool {
        if Demo.on { return true }
        var count: UInt32 = 0
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        guard CGGetActiveDisplayList(16, &ids, &count) == .success else { return false }
        let byUUID = Dictionary(ids.prefix(Int(count)).map { (uuid($0), $0) }, uniquingKeysWith: { a, _ in a })
        guard arrangement.placements.allSatisfy({ byUUID[$0.id] != nil }),
              let main = arrangement.placements.first(where: { $0.id == arrangement.mainID }) else { return false }
        var config: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&config) == .success else { return false }
        for place in arrangement.placements {
            // L'écran à l'origine devient l'écran principal.
            if CGConfigureDisplayOrigin(config, byUUID[place.id]!, Int32(place.x - main.x), Int32(place.y - main.y)) != .success {
                CGCancelDisplayConfiguration(config)
                return false
            }
        }
        return CGCompleteDisplayConfiguration(config, permanent ? .permanently : .forSession) == .success
    }
}
