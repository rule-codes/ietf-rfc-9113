internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Priority {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
        guard let priority = IETF.RFC.`9113`.Stream.Priority(payload, at: 0), payload.count == 5 else {
            throw .stream(header.stream, .frameSize, .size)
        }
        self.init(stream: header.stream, priority: priority)
    }
}
