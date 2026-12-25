public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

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

    public var flags: Flag {
        var flags: Flag = []
        switch self {
        case .data(let data):
            if data.end == .ended { flags.insert(.endStream) }
            if data.padding != nil { flags.insert(.padded) }

        case .headers(let headers):
            if headers.end == .ended { flags.insert(.endStream) }
            if headers.completion == .completed { flags.insert(.endHeaders) }
            if headers.padding != nil { flags.insert(.padded) }
            if headers.priority != nil { flags.insert(.priority) }

        case .promise(let promise):
            if promise.completion == .completed { flags.insert(.endHeaders) }
            if promise.padding != nil { flags.insert(.padded) }

        case .continuation(let continuation):
            if continuation.completion == .completed { flags.insert(.endHeaders) }

        case .settings(.acknowledgement):
            flags.insert(.acknowledgement)

        case .ping(let ping):
            if ping.acknowledgement == .acknowledged { flags.insert(.acknowledgement) }

        case .unknown(let unknown):
            flags = unknown.flags

        case .priority, .reset, .settings, .goaway, .window:
            break
        }
        return flags
    }
}
