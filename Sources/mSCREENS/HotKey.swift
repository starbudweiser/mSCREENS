import Carbon.HIToolbox

/// Raccourci global (Carbon), sans autorisation particulière.
@MainActor
final class HotKey {
    static let controlOption = UInt32(controlKey | optionKey)
    private static var actions: [UInt32: () -> Void] = [:]
    private static var installed = false
    private var reference: EventHotKeyRef?

    init(keyCode: UInt32, modifiers: UInt32, action: @escaping () -> Void) {
        let id = UInt32(Self.actions.count + 1)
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
}
