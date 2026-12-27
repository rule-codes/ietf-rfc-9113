import Byte
import IETF_RFC_7541
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Connection+Receive Tests` {

    private static func client(
        _ limits: HTTP2.Connection.Limits = .init()
    ) throws -> HTTP2.Connection {
        var client = try Peer.connected(limits: limits).client
        _ = try client.open(.get)
        _ = client.takeOutput()
        return client
    }

    @Test
    func `the largest and the smallest moment are counted from as any other`() throws {
        let least = Duration(attoseconds: .min)
        let most = Duration(attoseconds: .max)
        var limits = HTTP2.Connection.Limits()
        limits.pings = 1
        limits.period = .seconds(-2)
        let ping = HTTP2.Frame.ping(.init(opaque: .init(rawValue: 1)))
        var server = try Peer.connected(limits: limits).server
        #expect(try server.events(ping, at: .seconds(-1)) == [])
        #expect(try server.events(ping, at: most) == [])
        #expect(throws: HTTP2.Frame.Error.ending(.enhanceYourCalm, .flood(.pings))) {
            try server.events(ping, ping, at: least)
        }
    }

    @Test
    func `a period starts again at its exact end`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.pings = 1
        let ping = HTTP2.Frame.ping(.init(opaque: .init(rawValue: 1)))
        var server = try Peer.connected(limits: limits).server
        #expect(try server.events(ping, at: .seconds(29)) == [])
        #expect(try server.events(ping, at: .seconds(30)) == [])
        #expect(throws: HTTP2.Frame.Error.self) { try server.events(ping, at: .seconds(59)) }
    }

    @Test
    func `a preface is read whole and a wrong octet in it is seen at once`() throws {
        var server = try HTTP2.Connection(role: .server)
        #expect(try server.receive(Array(HTTP2.Connection.preface.dropLast()).span, at: .zero) == nil)
        let step = try #require(try server.receive(HTTP2.Connection.preface.span, at: .zero))
        #expect(step.count == 24 && step.event == nil)
        var other = try HTTP2.Connection(role: .server)
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .preface)) {
            try other.receive([Byte](utf8: "PRI * HTTP/1").span, at: .zero)
        }
    }

    @Test
    func `credit for a closed stream is dropped`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1), .cancel(1))
        #expect(try server.events(.credit(1, 1)) == [])
        #expect(try server.events(.cancel(1)) == [])
    }

    @Test
    func `credit on a stream the server only promised ends the connection`() throws {
        var client = try Self.client()
        _ = try client.events(.pushed(2, on: 1))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .state(.reservedRemote))) {
            try client.events(.credit(2, 1))
        }
    }

    @Test
    func `credit over the largest window resets the stream`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        #expect(try server.events(.credit(1, 0x7FFF_0000)) == [.window(1)])
        #expect(server.sendingWindow(of: 1)?.available == 0x7FFF_FFFF)
        #expect(try server.events(.credit(1, 1)) == [.refused(.refusing(1, .flowControl, .window))])
        #expect(server.state(of: 1) == .closed)
    }

    @Test
    func `priority and unknown frames reach the caller and count as empty`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.empties = 1
        let server = try Peer.connected(limits: limits).server
        let priority = HTTP2.Frame.Priority(
            stream: 1,
            priority: .init(dependency: 3, weight: .init(rawValue: 1), exclusivity: .exclusive)
        )
        let unknown = HTTP2.Frame.Unknown(kind: .init(rawValue: 0x20), flags: [], stream: 1, bytes: [])
        for (frame, event) in [
            (HTTP2.Frame.priority(priority), HTTP2.Connection.Event.priority(priority)),
            (.unknown(unknown), .unknown(unknown)),
        ] {
            var server = server
            #expect(try server.events(frame) == [event])
            #expect(throws: HTTP2.Frame.Error.ending(.enhanceYourCalm, .flood(.empties))) {
                try server.events(frame)
            }
        }
    }

    @Test
    func `an empty frame that ends a stream is no flood`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.empties = 0
        var server = try Peer.connected(limits: limits).server
        #expect(try server.events(.request(1), .octets(1), .octets(1, 0, .ended)).count == 3)
    }

    @Test
    func `an oversize frame on an idle stream ends the connection and on a reset one is dropped`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        try server.reset(1, .cancel)
        _ = server.takeOutput()
        #expect(try server.events(.octets(1, 16_385)) == [])
        #expect(server.receivingWindow(of: .connection)?.available == 49_150)
        #expect(throws: HTTP2.Frame.Error.ending(.frameSize, .size)) { try server.events(.octets(3, 16_385)) }
    }

    @Test
    func `a refused frame without data takes nothing from the window`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        let refused = [Byte](bitPatterns: [0, 0, 4, 8, 0, 0, 0, 0, 1, 0, 0, 0, 0] as [UInt8])
        #expect(try server.events(refused) == [.refused(.refusing(1, .protocol, .increment))])
        #expect(server.receivingWindow(of: .connection)?.available == 65_535)
    }

    @Test
    func `a frame the state does not allow ends the connection, and after an end resets the stream`() throws {
        var client = try Self.client()
        _ = try client.events(.pushed(2, on: 1))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .state(.reservedRemote))) {
            try client.events(.octets(2))
        }
        var server = try Peer.connected().server
        #expect(
            try server.events(.request(1, .ended), .request(1)).last
                == .refused(.refusing(1, .streamClosed, .state(.halfClosedRemote)))
        )
    }

    @Test
    func `a refused data frame inside a field block ends the connection`() throws {
        var server = try Peer.connected().server
        let start = HTTP2.Frame.headers(.init(stream: 1, fragment: [], completion: .continued))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .interrupted)) {
            try server.events(start, .octets(1, 16_385))
        }
    }

    @Test
    func `a promise is refused for an idle parent and for a stream that exists`() throws {
        var idle = try Self.client()
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .state(.idle))) { try idle.events(.pushed(2, on: 3)) }
        var twice = try Self.client()
        _ = try twice.events(.pushed(2, on: 1))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .promised)) { try twice.events(.pushed(2, on: 1)) }
    }

    @Test
    func `a promise on a stream the client reset is cancelled`() throws {
        var client = try Self.client()
        try client.reset(1, .cancel)
        #expect(try client.events(.pushed(2, on: 1)) == [.refused(.refusing(2, .cancel, .push))])
        #expect(try client.sent() == [.cancel(1), .cancel(2)])
    }

    @Test
    func `a promise on a stream that ended by itself ends the connection`() throws {
        var client = try Self.client()
        var none: ArraySlice<Byte> = []
        try client.send(&none, on: 1, end: .ended)
        let answer = HTTP2.Frame.headers(.init(stream: 1, fragment: [IETF.RFC.`7541`.Field].ok.block, end: .ended))
        _ = try client.events(answer)
        #expect(client.state(of: 1) == .closed)
        #expect(throws: HTTP2.Frame.Error.ending(.streamClosed, .state(.closed))) {
            try client.events(.pushed(2, on: 1))
        }
    }

    @Test
    func `a promise that crosses the end of push is cancelled`() throws {
        var client = try Self.client()
        try client.update([.init(identifier: .enablePush, value: 0)])
        #expect(try client.events(.pushed(2, on: 1)) == [.refused(.refusing(2, .cancel, .push))])
        _ = try client.events(.settings(.acknowledgement))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .push)) { try client.events(.pushed(4, on: 1)) }
    }

    @Test
    func `a promise after the last stream of a GOAWAY is dropped`() throws {
        var client = try Self.client()
        try client.goaway()
        #expect(try client.events(.pushed(2, on: 1)) == [])
        #expect(client.state(of: 2) == .closed)
    }

    @Test
    func `promises over the limit of streams are refused`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.streams = 1
        var client = try Self.client(limits)
        let events = try client.events(.pushed(2, on: 1), .pushed(4, on: 1))
        #expect(events.count == 2)
        #expect(events.last == .refused(.refusing(4, .refusedStream, .concurrency)))
        _ = try client.events(.cancel(2))
        #expect(try client.events(.pushed(6, on: 1)).count == 1)
        #expect(client.state(of: 6) == .reservedRemote)
    }

    @Test
    func `a promise with too long a field list is refused`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.fields = 100
        var client = try Self.client(limits)
        #expect(
            try client.events(.pushed(2, on: 1))
                == [.refused(.refusing(2, .enhanceYourCalm, .compression(.listSize)))]
        )
    }

    @Test
    func `dropped data is owed until a whole credit is due`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        try server.reset(1, .cancel)
        _ = server.takeOutput()
        _ = try server.events(.octets(1, 16_384), .octets(1, 16_383))
        #expect(server.output.isEmpty)
        #expect(server.receivingWindow(of: .connection)?.available == 32_768)
        _ = try server.events(.octets(1, 1))
        #expect(try server.sent() == [.credit(.connection, 32_768)])
        #expect(server.receivingWindow(of: .connection)?.available == 65_535)
    }

    @Test
    func `dropped data that the caller credited is not credited again over the largest window`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        try server.reset(1, .cancel)
        try server.credit(0x7FFF_0000, on: .connection)
        _ = try server.events(.octets(1, 16_384))
        try server.credit(16_384, on: .connection)
        _ = server.takeOutput()
        _ = try server.events(.octets(1, 16_384))
        #expect(server.output.isEmpty)
        _ = try server.events(.octets(1, 16_384), .octets(1, 16_384))
        #expect(try server.sent() == [.credit(.connection, 32_768)])
    }

    @Test
    func `a client opens with the preface of section 3.4`() throws {
        let client = try HTTP2.Connection(role: .client)
        #expect(client.output.starts(with: [Byte](utf8: "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n")))
        #expect(try HTTP2.Connection(role: .server).output.count == 15)
    }

    @Test
    func `a second GOAWAY may name the same stream`() throws {
        var client = try Self.client()
        #expect(try client.events(.goaway(1), .goaway(1)).count == 2)
    }

    @Test
    func `data that a refused stream drops is credited to the connection`() throws {
        var settings = HTTP2.Settings()
        settings.initialWindowSize = 16_383
        var server = try Peer.connected(server: settings).server
        _ = try server.events(.request(1), .request(3, .ended))
        _ = try server.events(.octets(1, 16_384))
        #expect(server.receivingWindow(of: .connection)?.available == 49_151)
        _ = try server.events(.octets(3, 16_384))
        #expect(server.receivingWindow(of: .connection)?.available == 65_535)
    }

    @Test
    func `a frame on a stream that ended by itself ends the connection until a later reset is forgotten`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.remembered = 1
        var server = try Peer.connected(limits: limits).server
        _ = try server.events(.request(1, .ended), .request(3), .request(5))
        try server.send(.ok, on: 1, end: .ended)
        try server.reset(3, .cancel)
        var early = server
        #expect(throws: HTTP2.Frame.Error.ending(.streamClosed, .state(.closed))) { try early.events(.octets(1)) }
        try server.reset(5, .cancel)
        #expect(try server.events(.octets(1), .octets(3), .octets(5)) == [])
    }

    @Test
    func `oversize data on a reset stream is credited to the connection`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        try server.reset(1, .cancel)
        _ = try server.events(.octets(1, 16_385), .octets(1, 16_385))
        #expect(server.receivingWindow(of: .connection)?.available == 65_535)
    }

    @Test
    func `a closed stream makes room for the next one on both sides`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.streams = 1
        var peer = try Peer.connected(limits: limits)
        for _ in 0..<3 {
            let id = try peer.client.open(.get, end: .ended)
            #expect(try peer.toServer().count == 1)
            let promised = try peer.server.promise(.get, on: id)
            try peer.server.send(.ok, on: promised, end: .ended)
            try peer.server.send(.ok, on: id, end: .ended)
            #expect(try peer.toClient().count == 3)
            #expect(peer.client.isDrained && peer.server.isDrained)
        }
    }

    @Test
    func `the streams of each side are counted apart`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.streams = 1
        var peer = try Peer.connected(limits: limits)
        let one = try peer.client.open(.get)
        _ = try peer.toServer()
        let two = try peer.server.promise(.get, on: one)
        try peer.server.send(.ok, on: two)
        #expect(try peer.toClient().count == 2)
        try peer.server.reset(two, .cancel)
        #expect(try peer.server.events(.request(3)) == [.refused(.refusing(3, .refusedStream, .concurrency))])
        #expect(throws: HTTP2.Connection.Error.concurrency) { try peer.client.open(.get) }
    }
}
