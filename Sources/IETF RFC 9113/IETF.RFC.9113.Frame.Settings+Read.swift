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
        guard payload.count.isMultiple(of: 6) else { throw .connection(.frameSize, .size) }
        var settings: [IETF.RFC.`9113`.Setting] = []
        settings.reserveCapacity(payload.count / 6)
        for offset in stride(from: 0, to: payload.count, by: 6) {
            let identifier = UInt16(payload.extracting(offset..<offset + 2), endianness: .big) ?? 0
            let setting = IETF.RFC.`9113`.Setting(
                identifier: IETF.RFC.`9113`.Setting.Identifier(rawValue: identifier),
                value: payload.word(at: offset + 2)
            )
            try setting.validate()
            settings.append(setting)
        }
        self = .values(settings)
    }
}
