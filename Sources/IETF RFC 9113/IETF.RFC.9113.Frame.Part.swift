public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public enum Part<Payload> {

        case data(
            stream: IETF.RFC.`9113`.Stream.ID,
            payload: Payload,
            end: IETF.RFC.`9113`.Stream.End,
            padding: Padding?
        )

        case headers(
            stream: IETF.RFC.`9113`.Stream.ID,
            fragment: Payload,
            end: IETF.RFC.`9113`.Stream.End,
            completion: IETF.RFC.`9113`.Field.Block.Completion,
            priority: IETF.RFC.`9113`.Stream.Priority?,
            padding: Padding?
        )

        case promise(
            stream: IETF.RFC.`9113`.Stream.ID,
            promised: IETF.RFC.`9113`.Stream.ID,
            fragment: Payload,
            completion: IETF.RFC.`9113`.Field.Block.Completion,
            padding: Padding?
        )

        case continuation(
            stream: IETF.RFC.`9113`.Stream.ID,
            fragment: Payload,
            completion: IETF.RFC.`9113`.Field.Block.Completion
        )

        case goaway(last: IETF.RFC.`9113`.Stream.ID, code: IETF.RFC.`9113`.Error.Code, debug: Payload)

        case unknown(kind: Kind, flags: Flag, stream: IETF.RFC.`9113`.Stream.ID, payload: Payload)
    }
}

extension IETF.RFC.`9113`.Frame.Part: Equatable where Payload: Equatable {}

extension IETF.RFC.`9113`.Frame.Part: Hashable where Payload: Hashable {}

extension IETF.RFC.`9113`.Frame.Part: Swift.Sendable where Payload: Swift.Sendable {}
