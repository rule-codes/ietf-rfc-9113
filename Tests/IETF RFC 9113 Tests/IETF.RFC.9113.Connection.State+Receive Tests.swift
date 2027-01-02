import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Connection.State+Receive Tests` {

    private typealias State = HTTP2.Connection.State

    @Test
    func `a skipped identifier is a protocol error and a closed one is not`() throws {
        var state = try State.connected(.server)
        _ = try state.receive(.headers(1, end: .ended))
        _ = try state.send(.headers(1, end: .ended))
        _ = try state.receive(.headers(9, end: .open))
        #expect(state[3] == .closed && state.closure(of: 3) == .skipped && state.closure(of: 7) == .skipped)
        #expect(state.closure(of: 1) == .ended && state.closure(of: 9) == nil && state.closure(of: 11) == nil)
        for id in [3, 5, 7] as [HTTP2.Stream.ID] {
            for signal in [
                HTTP2.Connection.Signal.headers(id, end: .open), .data(id, size: 0, end: .open), .reset(id, .cancel),
                .window(id, 1),
            ] {
                #expect(throws: HTTP2.Frame.Error.ending(.protocol, .identifier)) { try state.receive(signal) }
            }
        }
        #expect(throws: HTTP2.Frame.Error.ending(.streamClosed, .state(.closed))) {
            try state.receive(.headers(1, end: .open))
        }
    }

    @Test
    func `a promise that skips identifiers leaves them skipped`() throws {
        var state = try State.connected(.client)
        _ = try state.send(.headers(1, end: .open))
        #expect(try state.receive(.promise(6, on: 1)) == .reserved(6))
        #expect(state.closure(of: 2) == .skipped && state.closure(of: 4) == .skipped)
        for id in [1, 3, 4, 6] as [HTTP2.Stream.ID] {
            #expect(throws: HTTP2.Frame.Error.ending(.protocol, .promised)) { try state.receive(.promise(id, on: 1)) }
        }
    }

    @Test
    func `frames in flight after a reset are dropped and count against the connection`() throws {
        var state = try State.connected(.server)
        _ = try state.receive(.headers(1, end: .open))
        #expect(try state.send(.reset(1, .cancel)) == .closed(1))
        #expect(state.closure(of: 1) == .resetLocal(.cancel))
        for signal in [
            HTTP2.Connection.Signal.headers(1, end: .open), .data(1, size: 10, end: .open), .window(1, 1),
            .reset(1, .cancel),
        ] {
            #expect(try state.receive(signal) == .dropped)
        }
        #expect(state.receivingWindow(of: .connection)?.available == 65_525)
    }

    @Test
    func `a reset is remembered for the stated number of streams, and later frames are faults`() throws {
        var state = try State.connected(.server, remembered: 2)
        for id in [1, 3, 5, 7] as [HTTP2.Stream.ID] { _ = try state.receive(.headers(id, end: .open)) }
        for id in [1, 3, 5] as [HTTP2.Stream.ID] { _ = try state.send(.reset(id, .cancel)) }
        #expect(state.closure(of: 1) == nil && state.closure(of: 3) == .resetLocal(.cancel))
        #expect(try state.receive(.data(3, size: 1, end: .open)) == .dropped)
        #expect(throws: HTTP2.Frame.Error.ending(.streamClosed, .state(.closed))) {
            try state.receive(.data(1, size: 1, end: .open))
        }
        _ = try state.send(.reset(7, .cancel))
        #expect(state.closure(of: 3) == nil && state.closure(of: 7) == .resetLocal(.cancel))
    }

    @Test
    func `resets of the peer and skipped identifiers do not push out our own resets`() throws {
        var state = try State.connected(.server, remembered: 1)
        for id in [1, 3, 5, 11] as [HTTP2.Stream.ID] { _ = try state.receive(.headers(id, end: .open)) }
        _ = try state.send(.reset(1, .cancel))
        for id in [3, 5] as [HTTP2.Stream.ID] { _ = try state.receive(.reset(id, .cancel)) }
        #expect(state.closure(of: 1) == .resetLocal(.cancel) && state.closure(of: 3) == nil)
        #expect(try state.receive(.data(1, size: 1, end: .open)) == .dropped)
    }

    @Test
    func `a promise that the peer may still make reserves its stream`() throws {
        var state = try State.connected(.client)
        _ = try state.send(.headers(1, end: .open))
        _ = try state.send(.headers(3, end: .open))
        _ = try state.send(.settings([.init(identifier: .enablePush, value: 0)]))
        #expect(try state.receive(.promise(2, on: 3)) == .reserved(2))
        _ = try state.send(.reset(1, .cancel))
        #expect(try state.receive(.promise(4, on: 1)) == .reserved(4))
        _ = try state.receive(.acknowledgement)
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .push)) { try state.receive(.promise(6, on: 3)) }
    }

    @Test
    func `a frame after the reset of the peer itself is a fault`() throws {
        var state = try State.connected(.server)
        _ = try state.receive(.headers(1, end: .open))
        #expect(try state.receive(.reset(1, .internal)) == .closed(1))
        #expect(state.closure(of: 1) == .resetRemote(.internal))
        #expect(throws: HTTP2.Frame.Error.ending(.streamClosed, .state(.closed))) {
            try state.receive(.data(1, size: 1, end: .open))
        }
    }

    @Test
    func `a stream over the maximum is refused and its reset may be sent once`() throws {
        let one = HTTP2.Setting(identifier: .maximumConcurrentStreams, value: 1)
        var state = try State.connected(.server, local: [one])
        _ = try state.receive(.headers(1, end: .open))
        #expect(throws: HTTP2.Frame.Error.refusing(3, .refusedStream, .concurrency)) {
            try state.receive(.headers(3, end: .open))
        }
        #expect(state.closure(of: 3) == .refused)
        #expect(try state.receive(.data(3, size: 1, end: .open)) == .dropped)
        #expect(try state.send(.reset(3, .refusedStream)) == .none)
        #expect(state.closure(of: 3) == .resetLocal(.refusedStream))
        #expect(throws: HTTP2.Frame.Error.refusing(3, .streamClosed, .state(.closed))) {
            try state.send(.reset(3, .refusedStream))
        }
    }

    @Test
    func `a fault of a stream leaves the stream until its reset is sent`() throws {
        var state = try State.connected(.server)
        _ = try state.receive(.headers(1, end: .ended))
        #expect(throws: HTTP2.Frame.Error.refusing(1, .streamClosed, .state(.halfClosedRemote))) {
            try state.receive(.data(1, size: 4, end: .open))
        }
        #expect(state.receivingWindow(of: .connection)?.available == 65_531)
        #expect(state[1] == .halfClosedRemote)
        #expect(try state.send(.reset(1, .streamClosed)) == .closed(1))
    }

    @Test
    func `a GOAWAY closes the streams it leaves out, twice included, and its last stream only falls`() throws {
        var state = try State.connected(.client)
        for id in [1, 3, 5, 7] as [HTTP2.Stream.ID] { _ = try state.send(.headers(id, end: .open)) }
        #expect(try state.receive(.goaway(last: 3)) == .goaway(closed: [5, 7]))
        #expect(state.closure(of: 5) == .goawayRemote && state.goawayReceived == 3)
        #expect(try state.receive(.goaway(last: 3)) == .goaway(closed: []))
        #expect(try state.receive(.goaway(last: 1)) == .goaway(closed: [3]))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .goaway)) { try state.receive(.goaway(last: 3)) }
        #expect(state[1] == .open)
    }

    @Test
    func `frames on streams after the last of a GOAWAY that was sent are dropped`() throws {
        var state = try State.connected(.server)
        for id in [1, 3] as [HTTP2.Stream.ID] { _ = try state.receive(.headers(id, end: .open)) }
        #expect(try state.send(.goaway(last: 1)) == .goaway(closed: [3]))
        #expect(state.closure(of: 3) == .goawayLocal)
        #expect(try state.receive(.data(3, size: 1, end: .open)) == .dropped)
        #expect(try state.receive(.headers(5, end: .open)) == .dropped)
        #expect(try state.receive(.data(5, size: 1, end: .ended)) == .dropped)
        #expect(state.closure(of: 5) == .goawayLocal && state[1] == .open)
    }

    @Test
    func `a stream the peer reset is dropped too once a GOAWAY leaves it out`() throws {
        var state = try State.connected(.server)
        for id in [1, 3] as [HTTP2.Stream.ID] { _ = try state.receive(.headers(id, end: .open)) }
        _ = try state.receive(.reset(3, .cancel))
        _ = try state.send(.goaway(last: 1))
        #expect(state.closure(of: 3) == .resetRemote(.cancel))
        #expect(try state.receive(.data(3, size: 1, end: .open)) == .dropped)
    }

    @Test
    func `frames on the connection itself that belong on a stream are protocol errors`() throws {
        var state = try State.connected(.server)
        for signal in [
            HTTP2.Connection.Signal.headers(.connection, end: .open), .data(.connection, size: 1, end: .open),
            .reset(.connection, .cancel),
        ] {
            #expect(throws: HTTP2.Frame.Error.ending(.protocol, .identifier)) { try state.receive(signal) }
        }
    }

    @Test
    func `a promised stream opens with its response, and at once closes when that ends it`() throws {
        var state = try State.connected(.client)
        _ = try state.send(.headers(1, end: .ended))
        _ = try state.receive(.promise(2, on: 1))
        _ = try state.receive(.promise(4, on: 1))
        #expect(try state.receive(.headers(2, end: .open)) == .opened(2))
        #expect(try state.receive(.headers(4, end: .ended)) == .passed(4))
    }
}
