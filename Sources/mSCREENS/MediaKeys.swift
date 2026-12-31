import AppKit
import AudioToolbox
import CoreAudio

/// Touches de luminosité et de volume du clavier : elles agissent sur l'écran où se trouve le curseur.
/// Interception sur un fil dédié ; seules les touches prises en charge sont retenues, tout le reste passe.
/// La luminosité de l'écran intégré reste à macOS, et le volume aussi tant que la sortie audio sait se régler.
final class MediaKeys: @unchecked Sendable {
    enum Key: Sendable { case brightnessUp, brightnessDown, volumeUp, volumeDown, mute }

    /// Écran visé, touche, réglage fin (⇧⌥).
    private let handler: @MainActor @Sendable (CGDirectDisplayID, Key, Bool) -> Void
    private let lock = NSLock()
    private var volumeScreens: Set<CGDirectDisplayID> = []
    private var tap: CFMachPort?
    private var loop: CFRunLoop?
    private var held: Set<Int> = []

    init(handler: @escaping @MainActor @Sendable (CGDirectDisplayID, Key, Bool) -> Void) { self.handler = handler }

    static var allowed: Bool { CGPreflightListenEventAccess() }

    /// Écrans dont le volume se règle par DDC.
    func setVolumeScreens(_ screens: Set<CGDirectDisplayID>) { lock.withLock { volumeScreens = screens } }

    var running: Bool { lock.withLock { tap != nil } }

    /// Faux si macOS refuse l'interception (autorisation manquante).
    @discardableResult
    func start() -> Bool {
        if running { return true }
        if SystemAccess.state == .partial { return false }      // macOS 27.3 : l'écoute démarrerait sans rien recevoir
        let mask: CGEventMask = 1 << 14 | 1 << CGEventType.keyDown.rawValue | 1 << CGEventType.keyUp.rawValue
        let callback: CGEventTapCallBack = { _, type, event, info in
            let keys = Unmanaged<MediaKeys>.fromOpaque(info!).takeUnretainedValue()
            return keys.handle(type, event) ? nil : Unmanaged.passUnretained(event)
        }
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                          eventsOfInterest: mask, callback: callback,
                                          userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }
        lock.withLock { self.tap = tap }
        let thread = Thread { [self] in
            guard let source = CFMachPortCreateRunLoopSource(nil, tap, 0) else { return }
            let current = CFRunLoopGetCurrent()!
            lock.withLock { loop = current }
            CFRunLoopAddSource(current, source, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
            CFRunLoopRun()
        }
        thread.name = "mSCREENS.keys"
        thread.start()
        return true
    }

    func stop() {
        let (tap, loop) = lock.withLock { () -> (CFMachPort?, CFRunLoop?) in
            defer { self.tap = nil; self.loop = nil; held = [] }
            return (self.tap, self.loop)
        }
        guard let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        CFMachPortInvalidate(tap)
        if let loop { CFRunLoopStop(loop) }
    }

    /// Vrai : la touche est prise en charge et ne va pas plus loin.
    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout {
            if let tap = lock.withLock({ tap }) { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        }
        let key: Key, code: Int, down: Bool
        if type.rawValue == 14 {
            // Événement système « touche spéciale » : code dans les 16 bits hauts, état dans l'octet suivant.
            guard let ns = NSEvent(cgEvent: event), ns.subtype.rawValue == 8 else { return false }
            code = (ns.data1 & 0xFFFF0000) >> 16
            down = (ns.data1 & 0xFF00) >> 8 == 0x0A
            switch code {
            case 0: key = .volumeUp
            case 1: key = .volumeDown
            case 2: key = .brightnessUp
            case 3: key = .brightnessDown
            case 7: key = .mute
            default: return false
            }
        } else if type == .keyDown || type == .keyUp {
            let keycode = event.getIntegerValueField(.keyboardEventKeycode)
            guard keycode == 144 || keycode == 145 else { return false }
            key = keycode == 144 ? .brightnessUp : .brightnessDown
            code = Int(keycode)
            down = type == .keyDown
        } else {
            return false
        }
        // Le relâchement suit le sort de l'appui.
        if !down { return lock.withLock { held.remove(code) != nil } }

        var screen: CGDirectDisplayID = 0
        var count: UInt32 = 0
        guard CGGetDisplaysWithPoint(event.location, 1, &screen, &count) == .success, count == 1 else { return false }
        switch key {
        case .brightnessUp, .brightnessDown:
            if CGDisplayIsBuiltin(screen) != 0 { return false }
        case .volumeUp, .volumeDown, .mute:
            if !lock.withLock({ volumeScreens.contains(screen) }) || Self.systemVolumeAdjustable() { return false }
        }
        lock.withLock { _ = held.insert(code) }
        let fine = event.flags.contains([.maskShift, .maskAlternate])
        let target = screen
        let handler = handler
        DispatchQueue.main.async { MainActor.assumeIsolated { handler(target, key, fine) } }
        return true
    }

    private static func systemVolumeAdjustable() -> Bool {
        var device = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                                 mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr
        else { return true }
        var volume = AudioObjectPropertyAddress(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                                                mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
        var settable = DarwinBoolean(false)
        return AudioObjectHasProperty(device, &volume)
            && AudioObjectIsPropertySettable(device, &volume, &settable) == noErr && settable.boolValue
    }
}
