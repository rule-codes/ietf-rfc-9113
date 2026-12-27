import Byte
import IETF_RFC_7541
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Connection+Control Tests` {

    @Test
    func `credit widens the window of the connection and of a stream`() throws {
        var peer = try Peer.connected()
        let id = try peer.client.open(.get)
        _ = try peer.toServer()
        try peer.server.credit(5, on: .connection)
        try peer.server.credit(7, on: id)
        #expect(peer.server.receivingWindow(of: .connection)?.available == 65_540)
        #expect(peer.server.receivingWindow(of: id)?.available == 65_542)
        #expect(try peer.toClient() == [.window(.connection), .window(id)])
        #expect(peer.client.sendingWindow(of: .connection)?.available == 65_540)
        #expect(peer.client.sendingWindow(of: id)?.available == 65_542)
    }

    @Test
    func `credit for a stream that needs none sends nothing`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1, .ended), .request(3))
        try server.reset(3, .cancel)
        _ = server.takeOutput()
        try server.credit(1, on: 1)
        try server.credit(1, on: 3)
        #expect(server.output.isEmpty)
        #expect(server.receivingWindow(of: 1)?.available == 65_535)
        #expect(throws: HTTP2.Connection.Error.state(.idle)) { try server.credit(1, on: 5) }
    }

    @Test
    func `credit is refused on a stream the server only promised`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1))
        let two = try server.promise(.get, on: 1)
        #expect(throws: HTTP2.Connection.Error.state(.reservedLocal)) { try server.credit(1, on: two) }
    }

    @Test
    func `a reset closes the stream for both sides`() throws {
        var peer = try Peer.connected()
        let id = try peer.client.open(.get)
        _ = try peer.toServer()
        try peer.client.reset(id, .cancel)
        #expect(peer.client.state(of: id) == .closed)
        #expect(try peer.toServer() == [.reset(.init(stream: id, code: .cancel))])
        #expect(peer.server.state(of: id) == .closed)
        #expect(throws: HTTP2.Connection.Error.state(.closed)) { try peer.client.reset(id, .cancel) }
    }

    @Test
    func `a GOAWAY with more debug data than a frame holds is not sent`() throws {
        var server = try Peer.connected().server
        let debug = [Byte](repeating: Byte(bitPattern: 1), count: 16_384 - 7)
        #expect(throws: HTTP2.Connection.Error.frame(.ending(.frameSize, .size))) {
            try server.goaway(.none, debug: debug)
        }
        #expect(server.output.isEmpty)
        try server.goaway(.internal, debug: Array(debug.dropFirst()))
        #expect(
            try server.sent() == [.goaway(.init(last: 0, code: .internal, debug: Array(debug.dropFirst())))]
        )
    }

    @Test
    func `a GOAWAY drops the streams after the last one it names and never names a later one`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1), .request(3))
        let two = try server.promise(.get, on: 1)
        let four = try server.promise(.get, on: 1)
        _ = server.takeOutput()
        try server.goaway(last: 1)
        #expect(server.state(of: 1) == .open)
        #expect(server.state(of: 3) == .closed)
        #expect(server.state(of: two) == .reservedLocal && server.state(of: four) == .reservedLocal)
        #expect(try server.events(.octets(3), .request(5)) == [])
        try server.goaway(last: 3)
        #expect(try server.sent() == [.goaway(1), .goaway(1)])
    }

    @Test
    func `an ending connection names the last stream it still handles`() throws {
        var server = try Peer.connected().server
        _ = try server.events(.request(1), .request(3))
        try server.goaway(last: 1)
        _ = server.takeOutput()
        #expect(throws: HTTP2.Frame.Error.self) { try server.events(.settings(.acknowledgement)) }
        #expect(try server.sent() == [.goaway(.init(last: 1, code: .protocol))])
    }

    @Test
    func `a drained connection has no stream left`() throws {
        var client = try Peer.connected().client
        #expect(client.isDrained)
        let id = try client.open(.get)
        #expect(!client.isDrained)
        try client.reset(id, .cancel)
        #expect(client.isDrained)
    }
}
