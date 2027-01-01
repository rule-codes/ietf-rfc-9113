internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Settings {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        try Self.validate(header, payload)
        guard !header.flags.contains(.acknowledgement) else {
            self = .acknowledgement
            return
        }
        var settings: [IETF.RFC.`9113`.Setting] = []
        settings.reserveCapacity(payload.count / IETF.RFC.`9113`.Setting.count)
        var offset = 0
        while let setting = IETF.RFC.`9113`.Setting(payload, at: offset) {
            settings.append(setting)
            offset += IETF.RFC.`9113`.Setting.count
        }
        self = .values(settings)
    }

    static func validate(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream == .connection else { throw .connection(.protocol, .identifier) }
        let isSized =
            header.flags.contains(.acknowledgement)
            ? payload.isEmpty : payload.count.isMultiple(of: IETF.RFC.`9113`.Setting.count)
        guard isSized else { throw .connection(.frameSize, .size) }
        var offset = 0
        while let setting = IETF.RFC.`9113`.Setting(payload, at: offset) {
            try setting.validate()
            offset += IETF.RFC.`9113`.Setting.count
        }
    }
}
