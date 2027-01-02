public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Part {

    @inlinable
    public var kind: IETF.RFC.`9113`.Frame.Kind {
        switch self {
        case .data: .data
        case .headers: .headers
        case .promise: .promise
        case .continuation: .continuation
        case .goaway: .goaway
        case .unknown(let kind, _, _, _): kind
        }
    }

    @inlinable
    public var stream: IETF.RFC.`9113`.Stream.ID {
        switch self {
        case .data(let stream, _, _, _): stream
        case .headers(let stream, _, _, _, _, _): stream
        case .promise(let stream, _, _, _, _): stream
        case .continuation(let stream, _, _): stream
        case .goaway: .connection
        case .unknown(_, _, let stream, _): stream
        }
    }

    @inlinable
    public var flags: IETF.RFC.`9113`.Frame.Flag {
        var flags: IETF.RFC.`9113`.Frame.Flag = []
        switch self {
        case .data(_, _, let end, let padding):
            if end == .ended { flags.insert(.endStream) }
            if padding != nil { flags.insert(.padded) }

        case .headers(_, _, let end, let completion, let priority, let padding):
            if end == .ended { flags.insert(.endStream) }
            if completion == .completed { flags.insert(.endHeaders) }
            if padding != nil { flags.insert(.padded) }
            if priority != nil { flags.insert(.priority) }

        case .promise(_, _, _, let completion, let padding):
            if completion == .completed { flags.insert(.endHeaders) }
            if padding != nil { flags.insert(.padded) }

        case .continuation(_, _, let completion):
            if completion == .completed { flags.insert(.endHeaders) }

        case .unknown(_, let unknown, _, _):
            flags = unknown

        case .goaway:
            break
        }
        return flags
    }

    @inlinable
    public var padding: IETF.RFC.`9113`.Frame.Padding? {
        switch self {
        case .data(_, _, _, let padding): padding
        case .headers(_, _, _, _, _, let padding): padding
        case .promise(_, _, _, _, let padding): padding
        case .continuation, .goaway, .unknown: nil
        }
    }

    @inlinable
    public var payload: Payload {
        switch self {
        case .data(_, let payload, _, _): payload
        case .headers(_, let fragment, _, _, _, _): fragment
        case .promise(_, _, let fragment, _, _): fragment
        case .continuation(_, let fragment, _): fragment
        case .goaway(_, _, let debug): debug
        case .unknown(_, _, _, let payload): payload
        }
    }

    public func map<Other, Failure: Swift::Error>(
        _ transform: (Payload) throws(Failure) -> Other
    ) throws(Failure) -> IETF.RFC.`9113`.Frame.Part<Other> {
        switch self {
        case .data(let stream, let payload, let end, let padding):
            .data(stream: stream, payload: try transform(payload), end: end, padding: padding)

        case .headers(let stream, let fragment, let end, let completion, let priority, let padding):
            .headers(
                stream: stream,
                fragment: try transform(fragment),
                end: end,
                completion: completion,
                priority: priority,
                padding: padding
            )

        case .promise(let stream, let promised, let fragment, let completion, let padding):
            .promise(
                stream: stream,
                promised: promised,
                fragment: try transform(fragment),
                completion: completion,
                padding: padding
            )

        case .continuation(let stream, let fragment, let completion):
            .continuation(stream: stream, fragment: try transform(fragment), completion: completion)

        case .goaway(let last, let code, let debug):
            .goaway(last: last, code: code, debug: try transform(debug))

        case .unknown(let kind, let flags, let stream, let payload):
            .unknown(kind: kind, flags: flags, stream: stream, payload: try transform(payload))
        }
    }

    @inlinable
    func validate() throws(IETF.RFC.`9113`.Frame.Error) {
        switch self {
        case .data, .headers, .continuation:
            guard stream != .connection else { throw .connection(.protocol, .identifier) }

        case .promise(_, let promised, _, _, _):
            guard stream != .connection else { throw .connection(.protocol, .identifier) }
            guard promised != .connection else { throw .connection(.protocol, .promised) }

        case .unknown(let kind, _, _, _):
            guard kind.name == nil else { throw .connection(.internal, .identifier) }

        case .goaway:
            break
        }
    }
}
