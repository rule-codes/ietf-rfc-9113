internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Window {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard payload.count == 4, let word = payload.word(at: 0) else { throw .connection(.frameSize, .size) }
        guard let increment = Increment(rawValue: word & 0x7FFF_FFFF) else {
            throw .stream(header.stream, .protocol, .increment)
        }
        self.init(stream: header.stream, increment: increment)
    }
}
