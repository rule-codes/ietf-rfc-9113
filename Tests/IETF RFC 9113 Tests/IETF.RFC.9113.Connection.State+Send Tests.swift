import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Connection.State+Send Tests` {

    private typealias State = HTTP2.Connection.State

    @Test
    func `the caller names the identifiers and they only grow`() throws {
        var state = try State.connected(.client)
        #expect(try state.send(.headers(5, end: .open)) == .opened(5))
        #expect(throws: HTTP2.Frame.Error.refusing(3, .protocol, .identifier)) {
            try state.send(.headers(3, end: .open))
        }
        #expect(throws: HTTP2.Frame.Error.refusing(8, .protocol, .state(.idle))) {
            try state.send(.headers(8, end: .open))
        }
        #expect(try state.send(.headers(7, end: .open)) == .opened(7))
    }

    @Test
    func `a server names the streams it promises and opens none by itself`() throws {
        var state = try State.connected(.server)
        _ = try state.receive(.headers(1, end: .open))
        #expect(throws: HTTP2.Frame.Error.refusing(2, .protocol, .role)) { try state.send(.headers(2, end: .open)) }
        #expect(try state.send(.promise(4, on: 1)) == .reserved(4))
        #expect(throws: HTTP2.Frame.Error.refusing(2, .protocol, .promised)) { try state.send(.promise(2, on: 1)) }
        #expect(throws: HTTP2.Frame.Error.refusing(3, .protocol, .promised)) { try state.send(.promise(3, on: 1)) }
        #expect(throws: HTTP2.Frame.Error.refusing(4, .protocol, .state(.reservedLocal))) {
            try state.send(.promise(6, on: 4))
        }
        #expect(try state.send(.headers(4, end: .ended)) == .passed(4))
    }

    @Test
    func `queued frames are dropped after the peer reset their stream, and are faults once that is forgotten`() throws {
        var state = try State.connected(.client, remembered: 1)
        for id in [1, 3] as [HTTP2.Stream.ID] { _ = try state.send(.headers(id, end: .open)) }
        _ = try state.receive(.reset(1, .cancel))
        for signal in [
            HTTP2.Connection.Signal.headers(1, end: .ended), .data(1, size: 10, end: .open), .window(1, 1),
            .reset(1, .cancel),
        ] {
            #expect(try state.send(signal) == .dropped)
        }
        #expect(state.sendingWindow(of: .connection)?.available == 65_535)
        _ = try state.receive(.reset(3, .cancel))
        #expect(throws: HTTP2.Frame.Error.refusing(1, .streamClosed, .state(.closed))) {
            try state.send(.data(1, size: 10, end: .open))
        }
    }

    @Test
    func `nothing goes out on a stream the caller reset`() throws {
        var state = try State.connected(.client)
        _ = try state.send(.headers(1, end: .open))
        _ = try state.send(.reset(1, .cancel))
        #expect(throws: HTTP2.Frame.Error.refusing(1, .streamClosed, .state(.closed))) {
            try state.send(.data(1, size: 1, end: .open))
        }
        #expect(throws: HTTP2.Frame.Error.refusing(3, .protocol, .state(.idle))) { try state.send(.reset(3, .cancel)) }
    }

    @Test
    func `new streams are refused after a GOAWAY of the peer`() throws {
        var client = try State.connected(.client)
        _ = try client.send(.headers(1, end: .open))
        _ = try client.send(.headers(3, end: .open))
        _ = try client.receive(.goaway(last: 1))
        #expect(throws: HTTP2.Frame.Error.refusing(5, .refusedStream, .goaway)) {
            try client.send(.headers(5, end: .open))
        }
        #expect(try client.send(.data(3, size: 1, end: .open)) == .dropped)
        var server = try State.connected(.server)
        _ = try server.receive(.headers(1, end: .open))
        _ = try server.receive(.goaway(last: 0))
        #expect(throws: HTTP2.Frame.Error.refusing(2, .refusedStream, .goaway)) { try server.send(.promise(2, on: 1)) }
    }

    @Test
    func `the last stream of a GOAWAY that is sent only falls`() throws {
        var state = try State.connected(.server)
        _ = try state.send(.goaway(last: 7))
        _ = try state.send(.goaway(last: 7))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .goaway)) { try state.send(.goaway(last: 9)) }
        #expect(state.goawaySent == 7)
    }

    @Test
    func `data over a window is a fault that changes nothing`() throws {
        let small = HTTP2.Setting(identifier: .initialWindowSize, value: 10)
        var state = try State.connected(.client, remote: [small])
        _ = try state.send(.headers(1, end: .open))
        #expect(throws: HTTP2.Frame.Error.refusing(1, .flowControl, .window)) {
            try state.send(.data(1, size: 11, end: .open))
        }
        #expect(throws: HTTP2.Frame.Error.ending(.flowControl, .window)) {
            try state.send(.data(1, size: 65_536, end: .open))
        }
        #expect(state.sendingWindow(of: 1)?.available == 10)
        #expect(state.sendingWindow(of: .connection)?.available == 65_535)
    }

    @Test
    func `the maximum of the peer holds for streams that are active`() throws {
        let one = HTTP2.Setting(identifier: .maximumConcurrentStreams, value: 1)
        var state = try State.connected(.client, remote: [one])
        _ = try state.send(.headers(1, end: .ended))
        #expect(throws: HTTP2.Frame.Error.refusing(3, .refusedStream, .concurrency)) {
            try state.send(.headers(3, end: .open))
        }
        #expect(state[3] == .idle)
        _ = try state.receive(.headers(1, end: .ended))
        #expect(try state.send(.headers(3, end: .open)) == .opened(3))
    }

    @Test
    func `credit widens the window of a stream and of the connection`() throws {
        var state = try State.connected(.client)
        _ = try state.send(.headers(1, end: .open))
        guard case .window(1, let stream) = try state.send(.window(1, 5)),
            case .window(.connection, let connection) = try state.send(.window(.connection, 7))
        else {
            Issue.record("no window was answered")
            return
        }
        #expect(stream.available == 65_540 && connection.available == 65_542)
    }
}
