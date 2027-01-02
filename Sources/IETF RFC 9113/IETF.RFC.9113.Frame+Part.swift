public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    public init(_ part: Part<[Byte]>) {
        self =
            switch part {
            case .data(let stream, let payload, let end, let padding):
                .data(Data(stream: stream, bytes: payload, end: end, padding: padding))

            case .headers(let stream, let fragment, let end, let completion, let priority, let padding):
                .headers(
                    Headers(
                        stream: stream,
                        fragment: fragment,
                        end: end,
                        completion: completion,
                        priority: priority,
                        padding: padding
                    )
                )

            case .promise(let stream, let promised, let fragment, let completion, let padding):
                .promise(
                    Promise(
                        stream: stream,
                        promised: promised,
                        fragment: fragment,
                        completion: completion,
                        padding: padding
                    )
                )

            case .continuation(let stream, let fragment, let completion):
                .continuation(Continuation(stream: stream, fragment: fragment, completion: completion))

            case .goaway(let last, let code, let debug):
                .goaway(Goaway(last: last, code: code, debug: debug))

            case .unknown(let kind, let flags, let stream, let payload):
                .unknown(Unknown(kind: kind, flags: flags, stream: stream, bytes: payload))
            }
    }

    @inlinable
    public var part: Part<[Byte]>? {
        switch self {
        case .data(let data):
            .data(stream: data.stream, payload: data.bytes, end: data.end, padding: data.padding)

        case .headers(let headers):
            .headers(
                stream: headers.stream,
                fragment: headers.fragment,
                end: headers.end,
                completion: headers.completion,
                priority: headers.priority,
                padding: headers.padding
            )

        case .promise(let promise):
            .promise(
                stream: promise.stream,
                promised: promise.promised,
                fragment: promise.fragment,
                completion: promise.completion,
                padding: promise.padding
            )

        case .continuation(let continuation):
            .continuation(
                stream: continuation.stream,
                fragment: continuation.fragment,
                completion: continuation.completion
            )

        case .goaway(let goaway):
            .goaway(last: goaway.last, code: goaway.code, debug: goaway.debug)

        case .unknown(let unknown):
            .unknown(kind: unknown.kind, flags: unknown.flags, stream: unknown.stream, payload: unknown.bytes)

        case .priority, .reset, .settings, .ping, .window:
            nil
        }
    }
}
