import Byte
import IETF_RFC_7541
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Connection+Settings Tests` {

    @Test
    func `a connection announces every setting that is not initial`() throws {
        var settings = HTTP2.Settings()
        settings.headerTableSize = 100
        settings.push = .disabled
        settings.maximumConcurrentStreams = 7
        settings.initialWindowSize = 10
        settings.maximumFrameSize = try #require(.init(rawValue: 20_000))
        settings.maximumHeaderListSize = 300
        var peer = try Peer(client: settings)
        let values: [HTTP2.Setting] = [
            .init(identifier: .headerTableSize, value: 100),
            .init(identifier: .enablePush, value: 0),
            .init(identifier: .maximumConcurrentStreams, value: 7),
            .init(identifier: .initialWindowSize, value: 10),
            .init(identifier: .maximumFrameSize, value: 20_000),
            .init(identifier: .maximumHeaderListSize, value: 300),
        ]
        #expect(try peer.toServer() == [.settings(values)])
        #expect(peer.server.remote == settings)
        #expect(peer.client.local == HTTP2.Settings())
        #expect(try peer.toClient().last == .acknowledged)
        #expect(peer.client.local == settings)
    }

    @Test
    func `a list size announced later bounds the lists taken once the peer acknowledges it`() throws {
        var peer = try Peer.connected()
        try peer.server.update([.init(identifier: .maximumHeaderListSize, value: 100)])
        _ = try peer.toClient()
        _ = try peer.toServer()
        let fields = [IETF.RFC.`7541`.Field].get + [IETF.RFC.`7541`.Field].fields(("x-long", "value"))
        _ = try peer.client.open(fields, end: .ended)
        #expect(try peer.toServer() == [.refused(.refusing(1, .enhanceYourCalm, .compression(.listSize)))])
    }

    @Test
    func `a connection without settings of its own announces the limit of streams alone`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.streams = 8
        var peer = try Peer(limits: limits)
        #expect(
            try peer.toServer() == [.settings([.init(identifier: .maximumConcurrentStreams, value: 8)])]
        )
    }

    @Test
    func `a client may turn push off and on again, and a server only off`() throws {
        var peer = try Peer.connected()
        let on = HTTP2.Setting(identifier: .enablePush, value: 1)
        let off = HTTP2.Setting(identifier: .enablePush, value: 0)
        try peer.client.update([off])
        try peer.client.update([on])
        #expect(try peer.toServer() == [.settings([off]), .settings([on])])
        #expect(peer.server.remote.push == .enabled)
        #expect(throws: HTTP2.Connection.Error.role) { try peer.server.update([on]) }
        try peer.server.update([off])
        #expect(try peer.toClient().contains(.settings([off])))
    }

    @Test
    func `a value the document forbids is not announced`() throws {
        var client = try Peer.connected().client
        let wrong = HTTP2.Setting(identifier: .maximumFrameSize, value: 1)
        #expect(throws: HTTP2.Connection.Error.frame(.ending(.protocol, .setting(wrong)))) { try client.update([wrong]) }
        #expect(client.output.isEmpty)
    }

    @Test
    func `a larger frame size of the peer lets longer frames go out`() throws {
        var client = try Peer.connected().client
        _ = try client.events(.change(.maximumFrameSize, 20_000))
        _ = client.takeOutput()
        let id = try client.open(.get)
        var body = [Byte](repeating: Byte(bitPattern: 7), count: 20_000)[...]
        try client.send(&body, on: id)
        #expect(try client.sent().last == .octets(id, 20_000))
    }

    private static func opening(_ client: inout HTTP2.Connection) throws -> [Byte] {
        _ = client.takeOutput()
        _ = try client.open(.get)
        guard case .headers(let headers) = try client.sent().first else { throw HTTP2.Connection.Error.role }
        return Array(headers.fragment.prefix(2))
    }

    @Test
    func `the table of the peer bounds the encoder, and limits bound it too`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.table = 200
        var client = try Peer.connected(limits: limits).client
        let fields = try Self.opening(&client)
        _ = try client.events(.change(.headerTableSize, 1_000))
        #expect(try Self.opening(&client) == fields)
        _ = try client.events(.change(.headerTableSize, 50))
        #expect(try Self.opening(&client) == [Byte](bitPatterns: [0x3F, 50 - 31] as [UInt8]))
    }

    @Test
    func `a smaller table must be taken over by the peer once it was acknowledged`() throws {
        var peer = try Peer.connected()
        try peer.server.update([.init(identifier: .headerTableSize, value: 0)])
        _ = try peer.toClient()
        _ = try peer.toServer()
        var stale = peer.server
        #expect(throws: HTTP2.Frame.Error.ending(.compression, .compression(.missingSizeUpdate))) {
            try stale.events(.request(1))
        }
        _ = try peer.client.open(.get)
        #expect(try peer.toServer().count == 1)
    }

    @Test
    func `a larger initial window that overflows the window of a stream ends the connection`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        try server.credit(0x7FFF_0000, on: 1)
        try server.update([.init(identifier: .initialWindowSize, value: 65_536)])
        #expect(throws: HTTP2.Frame.Error.ending(.flowControl, .window)) {
            try server.events(.settings(.acknowledgement))
        }
    }

    @Test
    func `the initial window moves every open stream in both directions`() throws {
        var peer = try Peer.connected()
        let one = try peer.client.open(.get)
        let three = try peer.client.open(.get)
        _ = try peer.toServer()
        try peer.server.update([.init(identifier: .initialWindowSize, value: 70_000)])
        _ = try peer.toClient()
        _ = try peer.toServer()
        #expect(peer.client.sendingWindow(of: one)?.available == 70_000)
        #expect(peer.client.sendingWindow(of: three)?.available == 70_000)
        #expect(peer.server.receivingWindow(of: one)?.available == 70_000)
        #expect(peer.server.receivingWindow(of: three)?.available == 70_000)
        #expect(peer.client.sendingWindow(of: .connection)?.available == 65_535)
        let five = try peer.client.open(.get)
        #expect(peer.client.sendingWindow(of: five)?.available == 70_000)
    }
}
