import Byte
import IETF_RFC_7541
import IETF_RFC_9113

extension HTTP2.Frame {

    static func request(_ id: HTTP2.Stream.ID, _ end: HTTP2.Stream.End = .open) -> Self {
        .headers(.init(stream: id, fragment: [IETF.RFC.`7541`.Field].get.block, end: end))
    }

    static func octets(_ id: HTTP2.Stream.ID, _ count: Int = 1, _ end: HTTP2.Stream.End = .open) -> Self {
        .data(.init(stream: id, bytes: [Byte](repeating: Byte(bitPattern: 7), count: count), end: end))
    }

    static func pushed(_ promised: HTTP2.Stream.ID, on parent: HTTP2.Stream.ID) -> Self {
        .promise(.init(stream: parent, promised: promised, fragment: [IETF.RFC.`7541`.Field].get.block))
    }

    static func change(_ identifier: HTTP2.Setting.Identifier, _ value: UInt32) -> Self {
        .settings(.values([.init(identifier: identifier, value: value)]))
    }

    static func credit(_ id: HTTP2.Stream.ID, _ increment: HTTP2.Frame.Window.Increment) -> Self {
        .window(.init(stream: id, increment: increment))
    }

    static func cancel(_ id: HTTP2.Stream.ID) -> Self {
        .reset(.init(stream: id, code: .cancel))
    }

    static func goaway(_ last: HTTP2.Stream.ID) -> Self {
        .goaway(.init(last: last, code: .none))
    }
}

extension HTTP2.Frame.Error {

    static func ending(_ code: HTTP2.Error.Code, _ cause: Cause) -> Self {
        Self(scope: .connection, code: code, cause: cause)
    }

    static func refusing(_ id: HTTP2.Stream.ID, _ code: HTTP2.Error.Code, _ cause: Cause) -> Self {
        Self(scope: .stream(id), code: code, cause: cause)
    }
}
