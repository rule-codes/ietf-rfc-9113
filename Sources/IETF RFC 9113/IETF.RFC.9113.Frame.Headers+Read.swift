internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Headers {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
        let prioritized = header.flags.contains(.priority)
        let fixed = prioritized ? 5 : 0
        let stripped = try IETF.RFC.`9113`.Frame.Padding.strip(
            header,
            payload,
            fixed: fixed,
            tooShort: .connection(.frameSize, .size)
        )
        self.init(
            stream: header.stream,
            fragment: payload.bytes(in: stripped.content.lowerBound + fixed..<stripped.content.upperBound),
            end: header.flags.contains(.endStream) ? .ended : .open,
            completion: header.flags.contains(.endHeaders) ? .completed : .continued,
            priority: prioritized ? IETF.RFC.`9113`.Stream.Priority(payload, at: stripped.content.lowerBound) : nil,
            padding: stripped.padding
        )
    }
}
