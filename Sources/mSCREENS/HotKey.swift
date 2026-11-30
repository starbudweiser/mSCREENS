import Carbon.HIToolbox

/// Raccourci global (Carbon), sans autorisation particulière.
@MainActor
final class HotKey {
    static let controlOption = UInt32(controlKey | optionKey)
    private static var actions: [UInt32: () -> Void] = [:]
    private static var installed = false
    private var reference: EventHotKeyRef?
    private let id: UInt32
    private static var next: UInt32 = 1

    init(keyCode: UInt32, modifiers: UInt32, action: @escaping () -> Void) {
        id = Self.next
        Self.next += 1
        Self.actions[id] = action
        if !Self.installed {
            var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: OSType(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
                var pressed = EventHotKeyID()
                GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                                  MemoryLayout<EventHotKeyID>.size, nil, &pressed)
                let id = pressed.id
                MainActor.assumeIsolated { HotKey.actions[id]?() }
                return noErr
            }, 1, &type, nil, nil)
            Self.installed = true
        }
        RegisterEventHotKey(keyCode, modifiers, EventHotKeyID(signature: OSType(0x6D534352), id: id), GetApplicationEventTarget(), 0, &reference)
    }

    /// Code de la touche qui écrit ce caractère dans la disposition de clavier en cours (le M d'un AZERTY n'est pas
    /// à la place du M d'un QWERTY).
    static func keyCode(for character: Character) -> UInt32? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        return data.withUnsafeBytes { bytes -> UInt32? in
            let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress!
            for code in UInt16(0) ..< 128 {
                var dead: UInt32 = 0, length = 0
                var text = [UniChar](repeating: 0, count: 4)
                let status = UCKeyTranslate(layout, code, UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                                            OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &length, &text)
                if status == noErr, length == 1, String(utf16CodeUnits: text, count: 1) == String(character) {
                    return UInt32(code)
                }
            }
            return nil
        }
    }

    func unregister() {
        if let reference { UnregisterEventHotKey(reference) }
        reference = nil
        Self.actions[id] = nil
    }
}
