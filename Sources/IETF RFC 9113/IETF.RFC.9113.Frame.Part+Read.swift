internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Part where Payload == Swift.Range<Int> {

    init?(
        _ header: IETF.RFC.`9113`.Frame.Header,
        payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        let completion: IETF.RFC.`9113`.Field.Block.Completion =
            header.flags.contains(.endHeaders) ? .completed : .continued
        let end: IETF.RFC.`9113`.Stream.End = header.flags.contains(.endStream) ? .ended : .open
        switch header.kind {
        case .data:
            guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
            let stripped = try IETF.RFC.`9113`.Frame.Padding.strip(
                header,
                payload,
                fixed: 0,
                tooShort: .stream(header.stream, .frameSize, .size)
            )
            self = .data(
                stream: header.stream,
                payload: stripped.content..<stripped.end,
                end: end,
                padding: stripped.padding
            )

        case .headers:
            guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
            let prioritized = header.flags.contains(.priority)
            let stripped = try IETF.RFC.`9113`.Frame.Padding.strip(
                header,
                payload,
                fixed: prioritized ? 5 : 0,
                tooShort: .connection(.frameSize, .size)
            )
            self = .headers(
                stream: header.stream,
                fragment: stripped.content..<stripped.end,
                end: end,
                completion: completion,
                priority: prioritized ? IETF.RFC.`9113`.Stream.Priority(payload, at: stripped.start) : nil,
                padding: stripped.padding
            )

        case .promise:
            guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
            let stripped = try IETF.RFC.`9113`.Frame.Padding.strip(
                header,
                payload,
                fixed: 4,
                tooShort: .connection(.frameSize, .size)
            )
            guard
                let promised = payload.word(at: Int(stripped.start))
                    .map(IETF.RFC.`9113`.Stream.ID.init(discardingReserved:)),
                promised.isServerInitiated
            else { throw .connection(.protocol, .promised) }
            self = .promise(
                stream: header.stream,
                promised: promised,
                fragment: stripped.content..<stripped.end,
                completion: completion,
                padding: stripped.padding
            )

        case .continuation:
            guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
            self = .continuation(stream: header.stream, fragment: 0..<payload.count, completion: completion)

        case .goaway:
            guard header.stream == .connection else { throw .connection(.protocol, .identifier) }
            guard let last = payload.word(at: 0), let code = payload.word(at: 4) else {
                throw .connection(.frameSize, .size)
            }
            self = .goaway(
                last: IETF.RFC.`9113`.Stream.ID(discardingReserved: last),
                code: IETF.RFC.`9113`.Error.Code(rawValue: code),
                debug: 8..<payload.count
            )

        case .priority, .reset, .settings, .ping, .window:
            return nil

        default:
            self = .unknown(
                kind: header.kind,
                flags: header.flags,
                stream: header.stream,
                payload: 0..<payload.count
            )
        }
    }
}
