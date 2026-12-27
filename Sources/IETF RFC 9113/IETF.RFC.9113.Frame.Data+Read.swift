internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Data {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
        let stripped = try IETF.RFC.`9113`.Frame.Padding.strip(
            header,
            payload,
            fixed: 0,
            tooShort: .stream(header.stream, .frameSize, .size)
        )
        self.init(
            stream: header.stream,
            bytes: payload.bytes(from: stripped.content, to: stripped.end),
            end: header.flags.contains(.endStream) ? .ended : .open,
            padding: stripped.padding
        )
    }
}
