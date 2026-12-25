internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Ping {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream == .connection else { throw .connection(.protocol, .identifier) }
        guard payload.count == 8 else { throw .connection(.frameSize, .size) }
        self.init(
            opaque: Opaque(rawValue: UInt64(payload.word(at: 0)) << 32 | UInt64(payload.word(at: 4))),
            acknowledgement: header.flags.contains(.acknowledgement) ? .acknowledged : .requested
        )
    }
}
