import AppKit
import Carbon.HIToolbox

final class GlobalHotKey {
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let callback: () -> Void
    nonisolated(unsafe) private static var instances: [UInt32: GlobalHotKey] = [:]
    nonisolated(unsafe) private static var nextID: UInt32 = 1
    private let id: UInt32

    init?(keyCode: UInt32, modifierFlags: NSEvent.ModifierFlags, callback: @escaping () -> Void) {
        self.callback = callback
        self.id = GlobalHotKey.nextID
        GlobalHotKey.nextID += 1

        let mods = GlobalHotKey.carbonFlags(from: modifierFlags)
        let signature: OSType = OSType(0x56545454) // 'VTTT'
        let hotKeyID = EventHotKeyID(signature: signature, id: id)

        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let cbStatus = InstallEventHandler(GetApplicationEventTarget(), { _, event, _ -> OSStatus in
            guard let event else { return noErr }
            var hkID = EventHotKeyID()
            let s = GetEventParameter(
                event, EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID), nil,
                MemoryLayout<EventHotKeyID>.size, nil, &hkID
            )
            if s == noErr, let inst = GlobalHotKey.instances[hkID.id] {
                DispatchQueue.main.async { inst.callback() }
            }
            return noErr
        }, 1, &spec, nil, &handler)
        guard cbStatus == noErr else { return nil }

        var ref: EventHotKeyRef?
        let regStatus = RegisterEventHotKey(keyCode, mods, hotKeyID, GetApplicationEventTarget(), 0, &ref)
        guard regStatus == noErr, let r = ref else { return nil }
        self.ref = r
        GlobalHotKey.instances[id] = self
    }

    deinit {
        if let r = ref { UnregisterEventHotKey(r) }
        if let h = handler { RemoveEventHandler(h) }
        GlobalHotKey.instances[id] = nil
    }

    private static func carbonFlags(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var c: UInt32 = 0
        if flags.contains(.command)  { c |= UInt32(cmdKey) }
        if flags.contains(.option)   { c |= UInt32(optionKey) }
        if flags.contains(.control)  { c |= UInt32(controlKey) }
        if flags.contains(.shift)    { c |= UInt32(shiftKey) }
        return c
    }
}
