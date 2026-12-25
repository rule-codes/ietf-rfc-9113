internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Goaway {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream == .connection else { throw .connection(.protocol, .identifier) }
        guard payload.count >= 8 else { throw .connection(.frameSize, .size) }
        self.init(
            last: IETF.RFC.`9113`.Stream.ID(discardingReserved: payload.word(at: 0)),
            code: IETF.RFC.`9113`.Error.Code(rawValue: payload.word(at: 4)),
            debug: payload.bytes(in: 8..<payload.count)
        )
    }
}
