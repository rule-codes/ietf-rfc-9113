internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Reset {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
        guard payload.count == 4, let code = payload.word(at: 0) else { throw .connection(.frameSize, .size) }
        self.init(stream: header.stream, code: IETF.RFC.`9113`.Error.Code(rawValue: code))
    }
}
