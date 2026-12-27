internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Promise {

    init(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
        let stripped = try IETF.RFC.`9113`.Frame.Padding.strip(
            header,
            payload,
            fixed: 4,
            tooShort: .connection(.frameSize, .size)
        )
        guard
            let promised = payload.word(at: Int(stripped.start)).map(IETF.RFC.`9113`.Stream.ID.init(discardingReserved:)),
            promised.isServerInitiated
        else { throw .connection(.protocol, .promised) }
        self.init(
            stream: header.stream,
            promised: promised,
            fragment: payload.bytes(from: stripped.content, to: stripped.end),
            completion: header.flags.contains(.endHeaders) ? .completed : .continued,
            padding: stripped.padding
        )
    }
}
