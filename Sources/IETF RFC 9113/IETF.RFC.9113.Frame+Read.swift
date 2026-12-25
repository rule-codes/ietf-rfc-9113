internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    init(
        _ header: Header,
        payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        self =
            switch header.kind {
            case .data: .data(try Data(header, payload))
            case .headers: .headers(try Headers(header, payload))
            case .priority: .priority(try Priority(header, payload))
            case .reset: .reset(try Reset(header, payload))
            case .settings: .settings(try Settings(header, payload))
            case .promise: .promise(try Promise(header, payload))
            case .ping: .ping(try Ping(header, payload))
            case .goaway: .goaway(try Goaway(header, payload))
            case .window: .window(try Window(header, payload))
            case .continuation: .continuation(try Continuation(header, payload))

            default:
                .unknown(
                    Unknown(
                        kind: header.kind,
                        flags: header.flags,
                        stream: header.stream,
                        bytes: payload.bytes(in: 0..<payload.count)
                    )
                )
            }
    }
}
