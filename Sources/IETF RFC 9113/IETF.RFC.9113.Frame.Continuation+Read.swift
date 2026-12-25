internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Continuation {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
        self.init(
            stream: header.stream,
            fragment: payload.bytes(in: 0..<payload.count),
            completion: header.flags.contains(.endHeaders) ? .completed : .continued
        )
    }
}
