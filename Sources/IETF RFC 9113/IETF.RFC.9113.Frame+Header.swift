public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @inlinable
    public var kind: Kind {
        switch self {
        case .data: .data
        case .headers: .headers
        case .priority: .priority
        case .reset: .reset
        case .settings: .settings
        case .promise: .promise
        case .ping: .ping
        case .goaway: .goaway
        case .window: .window
        case .continuation: .continuation
        case .unknown(let unknown): unknown.kind
        }
    }

    @inlinable
    public var stream: IETF.RFC.`9113`.Stream.ID {
        switch self {
        case .data(let data): data.stream
        case .headers(let headers): headers.stream
        case .priority(let priority): priority.stream
        case .reset(let reset): reset.stream
        case .promise(let promise): promise.stream
        case .window(let window): window.stream
        case .continuation(let continuation): continuation.stream
        case .unknown(let unknown): unknown.stream
        case .settings, .ping, .goaway: .connection
        }
    }

    @inlinable
    public var flags: Flag {
        if let part { return part.flags }
        return switch self {
        case .settings(.acknowledgement): .acknowledgement
        case .ping(let ping) where ping.acknowledgement == .acknowledged: .acknowledgement
        default: []
        }
    }
}
