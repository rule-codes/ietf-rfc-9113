import Byte
import IETF_RFC_7541
import IETF_RFC_9113

struct Peer {

    var client: HTTP2.Connection

    var server: HTTP2.Connection

    init(
        client: HTTP2.Settings = .init(),
        server: HTTP2.Settings = .init(),
        limits: HTTP2.Connection.Limits = .init()
    ) throws {
        self.client = try .init(role: .client, settings: client, limits: limits)
        self.server = try .init(role: .server, settings: server, limits: limits)
    }
}

extension Peer {

    static func connected(
        client: HTTP2.Settings = .init(),
        server: HTTP2.Settings = .init(),
        limits: HTTP2.Connection.Limits = .init()
    ) throws -> Self {
        var peer = try Self(client: client, server: server, limits: limits)
        _ = try peer.toServer()
        _ = try peer.toClient()
        _ = try peer.toServer()
        return peer
    }

    mutating func toServer() throws -> [HTTP2.Connection.Event] {
        try server.events(client.takeOutput())
    }

    mutating func toClient() throws -> [HTTP2.Connection.Event] {
        try client.events(server.takeOutput())
    }
}

extension HTTP2.Connection {

    mutating func events(_ bytes: [Byte], at elapsed: Duration = .zero) throws -> [Event] {
        var rest = bytes[...]
        var events: [Event] = []
        while let step = try receive(Array(rest).span, at: elapsed) {
            rest = rest.dropFirst(step.count)
            if let event = step.event { events.append(event) }
        }
        return events
    }

    mutating func events(_ frames: HTTP2.Frame..., at elapsed: Duration = .zero) throws -> [Event] {
        var bytes: [Byte] = []
        for frame in frames {
            try HTTP2.Frame.Writer(maximum: .largest).write(frame, into: &bytes)
        }
        return try events(bytes, at: elapsed)
    }

    mutating func sent() throws -> [HTTP2.Frame] {
        var rest = takeOutput()[...]
        var frames: [HTTP2.Frame] = []
        while let reading = try HTTP2.Frame.Reader(maximum: .largest).read(Array(rest).span) {
            rest = rest.dropFirst(reading.count)
            if case .frame(let frame, _) = reading { frames.append(frame) }
        }
        return frames
    }
}

extension [IETF.RFC.`7541`.Field] {

    static func fields(_ pairs: (String, String)...) -> Self {
        pairs.map { .init(name: [Byte](utf8: $0.0), value: [Byte](utf8: $0.1)) }
    }

    static var get: Self { fields((":method", "GET"), (":scheme", "https"), (":path", "/")) }

    static var ok: Self { fields((":status", "200")) }

    var block: [Byte] {
        var encoder = IETF.RFC.`7541`.Encoder()
        return encoder.encode(self)
    }
}

extension HTTP2.Stream.ID: ExpressibleByIntegerLiteral {

    init(integerLiteral value: UInt32) {
        guard let checked = Self(rawValue: value) else { preconditionFailure("\(value) is out of range") }
        self = checked
    }
}

extension HTTP2.Frame.Window.Increment: ExpressibleByIntegerLiteral {

    init(integerLiteral value: UInt32) {
        guard let checked = Self(rawValue: value) else { preconditionFailure("\(value) is out of range") }
        self = checked
    }
}
