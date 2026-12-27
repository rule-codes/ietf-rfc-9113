internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Goaway {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream == .connection else { throw .connection(.protocol, .identifier) }
        guard let last = payload.word(at: 0), let code = payload.word(at: 4) else {
            throw .connection(.frameSize, .size)
        }
        self.init(
            last: IETF.RFC.`9113`.Stream.ID(discardingReserved: last),
            code: IETF.RFC.`9113`.Error.Code(rawValue: code),
            debug: payload.bytes(from: 8, to: payload.count)
        )
    }
}
