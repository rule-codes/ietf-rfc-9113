internal import Binary
internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Settings {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream == .connection else { throw .connection(.protocol, .identifier) }
        guard !header.flags.contains(.acknowledgement) else {
            guard payload.count == 0 else { throw .connection(.frameSize, .size) }
            self = .acknowledgement
            return
        }
        var settings: [IETF.RFC.`9113`.Setting] = []
        settings.reserveCapacity(payload.count / 6)
        var offset = 0
        while offset < payload.count {
            guard let identifier = payload.word(at: offset), let value = payload.word(at: offset + 2) else {
                throw .connection(.frameSize, .size)
            }
            settings.append(
                IETF.RFC.`9113`.Setting(
                    identifier: IETF.RFC.`9113`.Setting.Identifier(rawValue: UInt16(truncatingIfNeeded: identifier >> 16)),
                    value: value
                )
            )
            offset += 6
        }
        for setting in settings {
            try setting.validate()
        }
        self = .values(settings)
    }
}
