import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Connection.State Tests` {

    private typealias State = HTTP2.Connection.State

    private static func setting(_ identifier: HTTP2.Setting.Identifier, _ value: UInt32) -> HTTP2.Setting {
        .init(identifier: identifier, value: value)
    }

    @Test
    func `a server is told of a request and its response and answers each change`() throws {
        var state = try State.connected(.server)
        #expect(state[1] == .idle && state.closure(of: 1) == nil)
        #expect(try state.receive(.headers(1, end: .open)) == .opened(1))
        let data = try state.receive(.data(1, size: 5, end: .ended))
        let stream = try #require(state.receivingWindow(of: 1))
        let connection = try #require(state.receivingWindow(of: .connection))
        #expect(data == .data(1, .halfClosedRemote, window: stream, connection: connection))
        #expect(stream.available == 65_530 && connection.available == 65_530)
        #expect(try state.send(.headers(1, end: .open)) == .none)
        guard case .data(1, .closed, _, _) = try state.send(.data(1, size: 7, end: .ended)) else {
            Issue.record("the stream did not close")
            return
        }
        #expect(state.sendingWindow(of: .connection)?.available == 65_528)
        #expect(state.closure(of: 1) == .ended && state.isDrained)
    }

    @Test
    func `sent settings hold at their acknowledgement and received ones at once`() throws {
        var state = try State.connected(.server)
        _ = try state.receive(.headers(1, end: .open))
        _ = try state.receive(.data(1, size: 100, end: .open))
        _ = try state.send(.headers(1, end: .open))
        _ = try state.send(.data(1, size: 200, end: .open))
        let values = [
            Self.setting(.initialWindowSize, 40), Self.setting(.maximumFrameSize, 20_000),
            Self.setting(.headerTableSize, 0), Self.setting(.maximumHeaderListSize, 9),
            Self.setting(.maximumConcurrentStreams, 3),
        ]
        var wanted = HTTP2.Settings()
        try wanted.apply(values)
        #expect(try state.send(.settings(values)) == .none)
        #expect(state.local == HTTP2.Settings() && state.announced == wanted)
        #expect(state.receivingWindow(of: 1)?.available == 65_435)
        #expect(try state.receive(.acknowledgement) == .settings(values, from: .init(), to: wanted))
        #expect(state.local == wanted && state.receivingWindow(of: 1)?.available == -60)
        #expect(try state.receive(.settings(values)) == .settings(values, from: .init(), to: wanted))
        #expect(state.remote == wanted && state.sendingWindow(of: 1)?.available == -160)
        #expect(state.sendingWindow(of: .connection)?.available == 65_335)
        #expect(throws: HTTP2.Frame.Error.refusing(1, .flowControl, .window)) {
            try state.send(.data(1, size: 1, end: .open))
        }
        #expect(try state.receive(.window(1, 161)) != .none)
        #expect(state.sendingWindow(of: 1)?.available == 1)
    }

    @Test
    func `settings are acknowledged once each, in both directions`() throws {
        var state = try State.connected(.client)
        let error = HTTP2.Frame.Error.ending(.protocol, .acknowledgement)
        #expect(throws: error) { try state.receive(.acknowledgement) }
        #expect(throws: error) { try state.send(.acknowledgement) }
        _ = try state.receive(.settings([]))
        #expect(try state.send(.acknowledgement) == .none)
        #expect(throws: error) { try state.send(.acknowledgement) }
    }

    @Test
    func `push and extended CONNECT are values the caller reads`() throws {
        let connect = Self.setting(.enableConnectProtocol, 1)
        var client = try State.connected(.client, local: [Self.setting(.enablePush, 0)], remote: [connect])
        #expect(client.local.push == .disabled && client.remote.extendedConnect == .enabled)
        let off = Self.setting(.enableConnectProtocol, 0)
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .setting(off))) { try client.receive(.settings([off])) }
        let push = Self.setting(.enablePush, 1)
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .setting(push))) { try client.receive(.settings([push])) }
        var server = try State.connected(.server)
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .role)) { try server.send(.settings([push])) }
    }

    @Test(arguments: [HTTP2.Connection.Role.client, .server])
    func `a connection opens with its preface and settings on both sides`(role: HTTP2.Connection.Role) throws {
        let error = HTTP2.Frame.Error.ending(.protocol, .preface)
        for first in [HTTP2.Connection.Signal.ping, .other, .acknowledgement, .goaway(last: 0), .headers(1, end: .open)] {
            var state = State(role: role)
            #expect(throws: error) { try state.send(first) }
            #expect(throws: error) { try state.receive(first) }
            if role == .client { _ = try state.send(.preface) } else { _ = try state.receive(.preface) }
            #expect(throws: error) { try state.send(first) }
            #expect(throws: error) { try state.receive(first) }
        }
        var state = try State.connected(role)
        #expect(throws: error) { try state.receive(.preface) }
        #expect(throws: error) { try state.send(.preface) }
        #expect(try state.send(.ping) == .none && state.receive(.other) == .none)
    }

    @Test
    func `a client may send requests before the server says anything`() throws {
        var state = State(role: .client)
        _ = try state.send(.preface)
        _ = try state.send(.settings([]))
        #expect(try state.send(.headers(1, end: .ended)) == .opened(1))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .preface)) { try state.receive(.headers(1, end: .open)) }
    }

    @Test
    func `the next identifier follows the largest used`() throws {
        var state = try State.connected(.client)
        #expect(state.next == 1)
        _ = try state.send(.headers(5, end: .open))
        #expect(state.next == 7 && state.lastLocal == 5)
        _ = try state.send(.headers(0x7FFF_FFFF, end: .open))
        #expect(state.next == nil)
        #expect(try State.connected(.server).next == 2)
    }

    @Test
    func `a server is finished once no stream is left and none may come`() throws {
        var state = try State.connected(.server)
        _ = try state.receive(.headers(1, end: .ended))
        #expect(try state.send(.goaway(last: .largest)) == .goaway(closed: []))
        #expect(try state.receive(.headers(3, end: .ended)) == .opened(3))
        #expect(try state.send(.goaway(last: 3)) == .goaway(closed: []))
        #expect(try state.receive(.headers(5, end: .ended)) == .dropped)
        _ = try state.send(.headers(1, end: .ended))
        #expect(!state.isDrained && !state.isFinished)
        #expect(try state.send(.headers(3, end: .ended)) == .closed(3))
        #expect(state.isDrained && state.isFinished)
    }

    @Test
    func `a drained server that may still get a stream is not finished`() throws {
        var state = try State.connected(.server)
        #expect(state.isDrained && !state.isFinished)
        _ = try state.send(.goaway(last: .largest))
        #expect(state.isDrained && !state.isFinished)
        _ = try state.send(.goaway(last: 0))
        #expect(state.isFinished)
    }

    @Test
    func `the GOAWAY of a client ends neither side, since the client may still ask`() throws {
        var client = try State.connected(.client)
        var server = try State.connected(.server)
        _ = try client.send(.goaway(last: 0))
        _ = try server.receive(.goaway(last: 0))
        #expect(!client.isFinished && !server.isFinished)
        #expect(try client.send(.headers(1, end: .ended)) == .opened(1))
        #expect(try server.receive(.headers(1, end: .ended)) == .opened(1))
    }

    @Test
    func `a client is finished after a GOAWAY once its last stream closed`() throws {
        var state = try State.connected(.client)
        _ = try state.send(.headers(1, end: .ended))
        _ = try state.receive(.goaway(last: 1))
        #expect(!state.isFinished)
        #expect(try state.receive(.headers(1, end: .ended)) == .closed(1))
        #expect(state.isFinished)
    }
}
