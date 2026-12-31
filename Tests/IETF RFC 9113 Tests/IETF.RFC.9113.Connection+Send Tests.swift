import Byte
import IETF_RFC_7541
import Testing

@testable import IETF_RFC_9113

@Suite
struct `IETF.RFC.9113.Connection+Send Tests` {

    private static func bytes(_ count: Int) -> ArraySlice<Byte> {
        [Byte](repeating: Byte(bitPattern: 7), count: count)[...]
    }

    private static func long(_ count: Int) -> [IETF.RFC.`7541`.Field] {
        .fields(("x-long", String(repeating: "~", count: count)))
    }

    private static func lengths(_ output: [Byte]) throws -> [Int] {
        var rest = output[...]
        var lengths: [Int] = []
        while let reading = try HTTP2.Frame.Reader(maximum: .largest).read(Array(rest).span) {
            rest = rest.dropFirst(reading.count)
            lengths.append(reading.count - HTTP2.Frame.Header.count)
        }
        return lengths
    }

    @Test
    func `an ended connection sends nothing more`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        let error = HTTP2.Frame.Error.ending(.protocol, .state(.idle))
        #expect(throws: error) { try server.events(.octets(3)) }
        _ = server.takeOutput()
        let ended = HTTP2.Connection.Error.ended(error)
        #expect(throws: ended) { try server.send(.ok, on: 1) }
        #expect(throws: ended) {
            var body = Self.bytes(1)
            try server.send(&body, on: 1)
        }
        #expect(throws: ended) { try server.promise(.get, on: 1) }
        #expect(throws: ended) { try server.open(.get) }
        #expect(throws: ended) { try server.reset(1, .cancel) }
        #expect(throws: ended) { try server.credit(1, on: 1) }
        #expect(throws: ended) { try server.ping(.init(rawValue: 1)) }
        #expect(throws: ended) { try server.goaway() }
        #expect(throws: ended) { try server.update([]) }
        #expect(server.output.isEmpty)
    }

    @Test
    func `the last identifier is used and after it a new connection is needed`() throws {
        var client = try Peer.connected().client
        client.state.lastLocal = 0x7FFF_FFFD
        #expect(try client.open(.get) == .largest)
        #expect(throws: HTTP2.Connection.Error.exhausted) { try client.open(.get) }
    }

    @Test
    func `fields go only on a stream that may carry them`() throws {
        var client = try Peer.connected().client
        #expect(throws: HTTP2.Connection.Error.state(.idle)) { try client.send(.get, on: 1) }
        let id = try client.open(.get, end: .ended)
        #expect(throws: HTTP2.Connection.Error.state(.halfClosedLocal)) { try client.send(.get, on: id) }
    }

    @Test
    func `trailers end a stream`() throws {
        var peer = try Peer.connected()
        let id = try peer.client.open(.get)
        try peer.client.send(.fields(("x-sum", "1")), on: id, end: .ended)
        #expect(peer.client.state(of: id) == .halfClosedLocal)
        #expect(try peer.toServer().count == 2)
        #expect(peer.server.state(of: id) == .halfClosedRemote)
    }

    @Test
    func `the priority of a request arrives and counts against the size of its frame`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.block = .largest
        var peer = try Peer.connected(limits: limits)
        let priority = HTTP2.Stream.Priority(dependency: 0, weight: .init(rawValue: 9), exclusivity: .shared)
        _ = try peer.client.open(Self.long(40_000), priority: priority)
        #expect(try Self.lengths(peer.client.output).prefix(2) == [16_384, 16_384])
        guard case .headers(let headers) = try peer.toServer().first else { throw HTTP2.Connection.Error.role }
        #expect(headers.priority == priority && headers.fields == Self.long(40_000))
    }

    @Test
    func `a long promise is split over frames and joined again`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.block = .largest
        var peer = try Peer.connected(limits: limits)
        let one = try peer.client.open(.get)
        _ = try peer.toServer()
        _ = try peer.server.promise(Self.long(40_000), on: one)
        #expect(try Self.lengths(peer.server.output).prefix(2) == [16_384, 16_384])
        guard case .promise(let promise) = try peer.toClient().first else { throw HTTP2.Connection.Error.role }
        #expect(promise.fields == Self.long(40_000))
    }

    @Test
    func `only a server promises, and only on an open stream of the client`() throws {
        var peer = try Peer.connected()
        let one = try peer.client.open(.get)
        #expect(throws: HTTP2.Connection.Error.role) { try peer.client.promise(.get, on: one) }
        #expect(throws: HTTP2.Connection.Error.state(.idle)) { try peer.server.promise(.get, on: one) }
        _ = try peer.toServer()
        let two = try peer.server.promise(.get, on: one)
        #expect(two == 2)
        #expect(throws: HTTP2.Connection.Error.state(.reservedLocal)) { try peer.server.promise(.get, on: two) }
        try peer.server.send(.ok, on: two)
        #expect(throws: HTTP2.Connection.Error.state(.halfClosedRemote)) { try peer.server.promise(.get, on: two) }
        #expect(try peer.server.promise(.get, on: one) == 4)
    }

    @Test
    func `data goes only on a stream that is open`() throws {
        var client = try Peer.connected().client
        var body = Self.bytes(1)
        #expect(throws: HTTP2.Connection.Error.state(.idle)) { try client.send(&body, on: 1) }
        #expect(body.count == 1)
    }

    @Test
    func `no data and no end send no frame`() throws {
        var client = try Peer.connected().client
        let id = try client.open(.get)
        _ = client.takeOutput()
        var none = Self.bytes(0)
        try client.send(&none, on: id)
        #expect(client.output.isEmpty)
    }

    @Test
    func `a padded end waits until the window holds its padding`() throws {
        var settings = HTTP2.Settings()
        settings.initialWindowSize = 9
        var peer = try Peer.connected(server: settings)
        let id = try peer.client.open(.get)
        _ = try peer.toServer()
        var none = Self.bytes(0)
        try peer.client.send(&none, on: id, end: .ended, padding: .init(rawValue: 9))
        #expect(peer.client.output.isEmpty)
        #expect(peer.client.state(of: id) == .open)
        try peer.client.send(&none, on: id, end: .ended, padding: .init(rawValue: 8))
        #expect(peer.client.sendingWindow(of: id)?.available == 0)
        #expect(peer.client.sendingWindow(of: .connection)?.available == 65_526)
        #expect(
            try peer.toServer() == [.data(.init(stream: id, bytes: [], end: .ended, padding: .init(rawValue: 8)))]
        )
    }

    @Test
    func `padding leaves less room for data and never goes out alone`() throws {
        var settings = HTTP2.Settings()
        settings.initialWindowSize = 10
        var peer = try Peer.connected(server: settings)
        let id = try peer.client.open(.get)
        _ = try peer.toServer()
        var body = Self.bytes(5)
        try peer.client.send(&body, on: id, end: .ended, padding: .init(rawValue: 9))
        #expect(body.count == 5 && peer.client.output.isEmpty)
        try peer.client.send(&body, on: id, end: .ended, padding: .init(rawValue: 5))
        #expect(body.count == 1)
        #expect(peer.client.state(of: id) == .open)
        #expect(
            try peer.toServer() == [.data(.init(stream: id, bytes: Array(Self.bytes(4)), padding: .init(rawValue: 5)))]
        )
    }

    @Test
    func `an end needs no window even when the window is negative`() throws {
        var peer = try Peer.connected()
        let id = try peer.client.open(.get)
        var body = Self.bytes(100)
        try peer.client.send(&body, on: id)
        _ = try peer.client.events(.change(.initialWindowSize, 40))
        #expect(peer.client.sendingWindow(of: id)?.available == -60)
        _ = peer.client.takeOutput()
        try peer.client.send(&body, on: id, end: .ended)
        #expect(try peer.client.sent() == [.octets(id, 0, .ended)])
        #expect(peer.client.state(of: id) == .halfClosedLocal)
    }
}
