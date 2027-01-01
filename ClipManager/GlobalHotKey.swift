import Carbon.HIToolbox

@MainActor
enum GlobalHotKey {
    private static var key: EventHotKeyRef?
    private static var handler: EventHandlerRef?
    private static var action: (() -> Void)?

    static func start(_ onPress: @escaping () -> Void) -> OSStatus {
        stop()

        var type = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, _ in
                var id = EventHotKeyID()

                guard let event,
                      GetEventParameter(
                        event,
                        EventParamName(kEventParamDirectObject),
                        EventParamType(typeEventHotKeyID),
                        nil,
                        MemoryLayout<EventHotKeyID>.size,
                        nil,
                        &id
                      ) == noErr,
                      id.signature == 0x434C4950,
                      id.id == 1
                else {
                    return OSStatus(eventNotHandledErr)
                }

                Task { @MainActor in
                    GlobalHotKey.action?()
                }

                return noErr
            },
            1, &type, nil, &handler
        )

        guard status == noErr else { return status }

        action = onPress

        let result = RegisterEventHotKey(
            UInt32(kVK_ANSI_V),
            UInt32(cmdKey | shiftKey),
            EventHotKeyID(signature: 0x434C4950, id: 1),
            GetApplicationEventTarget(),
            0,
            &key
        )

        if result != noErr {
            stop()
        }

        return result
    }

    static func stop() {
        if let key {
            UnregisterEventHotKey(key)
        }

        if let handler {
            RemoveEventHandler(handler)
        }

        key = nil
        handler = nil
        action = nil
    }
}
