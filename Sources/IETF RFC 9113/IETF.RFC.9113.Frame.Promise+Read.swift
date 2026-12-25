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
        let promised = IETF.RFC.`9113`.Stream.ID(discardingReserved: payload.word(at: stripped.content.lowerBound))
        guard promised.isServerInitiated else { throw .connection(.protocol, .promised) }
        self.init(
            stream: header.stream,
            promised: promised,
            fragment: payload.bytes(in: stripped.content.lowerBound + 4..<stripped.content.upperBound),
            completion: header.flags.contains(.endHeaders) ? .completed : .continued,
            padding: stripped.padding
        )
    }
}
