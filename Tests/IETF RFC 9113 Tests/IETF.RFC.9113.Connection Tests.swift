import Byte
import IETF_RFC_7541
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Connection Tests` {

    private static func bytes(_ count: Int) -> [Byte] {
        [Byte](repeating: Byte(bitPattern: 7), count: count)
    }

    private static func headers(_ id: HTTP2.Stream.ID, _ end: HTTP2.Stream.End = .open) -> HTTP2.Frame {
        .headers(.init(stream: id, fragment: [IETF.RFC.`7541`.Field].get.block, end: end))
    }

    private static func data(
        _ id: HTTP2.Stream.ID,
        _ count: Int = 1,
        _ end: HTTP2.Stream.End = .open,
        padding: HTTP2.Frame.Padding? = nil
    ) -> HTTP2.Frame {
        .data(.init(stream: id, bytes: bytes(count), end: end, padding: padding))
    }

    private static func setting(_ identifier: HTTP2.Setting.Identifier, _ value: UInt32) -> HTTP2.Frame {
        .settings(.values([.init(identifier: identifier, value: value)]))
    }

    private static func reset(_ id: HTTP2.Stream.ID) -> HTTP2.Frame {
        .reset(.init(stream: id, code: .cancel))
    }

    private static func goaway(_ last: HTTP2.Stream.ID) -> HTTP2.Frame {
        .goaway(.init(last: last, code: .none))
    }

    private static let ping = HTTP2.Frame.ping(.init(opaque: .init(rawValue: 1)))

    private static func ending(
        _ connection: HTTP2.Connection,
        _ frames: [HTTP2.Frame]
    ) throws -> HTTP2.Error.Code {
        var connection = connection
        _ = connection.takeOutput()
        let error = try #require(throws: HTTP2.Frame.Error.self) {
            for frame in frames { _ = try connection.events(frame) }
        }
        #expect(error.scope == .connection)
        guard case .goaway(let goaway) = try connection.sent().last else {
            Issue.record("no GOAWAY was sent")
            return error.code
        }
        #expect(goaway.code == error.code)
        #expect(throws: error) { try connection.events(ping) }
        return error.code
    }

    @Test
    func `a request and its response close the stream on both sides`() throws {
        var peer = try Peer.connected()
        let id = try peer.client.open(.get)
        var body = Self.bytes(3)[...]
        try peer.client.send(&body, on: id, end: .ended)
        #expect(body.isEmpty)
        let request = try peer.toServer()
        #expect(request.count == 2)
        guard case .headers(let headers) = request.first else { throw HTTP2.Connection.Error.role }
        #expect(headers.stream == 1 && headers.fields == .get && headers.end == .open)
        #expect(request.last == .data(.init(stream: 1, bytes: Self.bytes(3), end: .ended)))
        #expect(peer.server.state(of: id) == .halfClosedRemote)
        #expect(peer.client.state(of: id) == .halfClosedLocal)
        try peer.server.send(.ok, on: id, end: .ended)
        guard case .headers(let response) = try peer.toClient().first else { throw HTTP2.Connection.Error.role }
        #expect(response.fields == .ok && response.end == .ended)
        #expect(peer.server.state(of: id) == .closed)
        #expect(peer.client.state(of: id) == .closed)
        #expect(peer.client.isDrained && peer.server.isDrained)
        #expect(try peer.client.open(.get) == 3)
    }

    @Test
    func `octets may arrive one at a time`() throws {
        var peer = try Peer()
        _ = try peer.client.open(.get, end: .ended)
        var waiting: [Byte] = []
        var events: [HTTP2.Connection.Event] = []
        for byte in peer.client.takeOutput() {
            waiting.append(byte)
            while let step = try peer.server.receive(waiting.span, at: .zero) {
                waiting.removeFirst(step.count)
                if let event = step.event { events.append(event) }
            }
        }
        #expect(waiting.isEmpty)
        guard case .headers(let headers) = events.last else { throw HTTP2.Connection.Error.role }
        #expect(headers.fields == .get && headers.end == .ended)
    }

    @Test
    func `a large field section is split over frames and joined again`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.block = .largest
        var peer = try Peer.connected(limits: limits)
        let fields = [IETF.RFC.`7541`.Field].fields(("x-long", String(repeating: "~", count: 40_000)))
        _ = try peer.client.open(fields)
        let output = peer.client.output
        var frames = peer.client
        #expect(try frames.sent().map(\.kind) == [.headers, .continuation, .continuation])
        guard case .headers(let headers) = try peer.server.events(output).first else {
            throw HTTP2.Connection.Error.role
        }
        #expect(headers.fields == fields)
    }

    @Test
    func `a server refuses a wrong preface`() throws {
        var server = try HTTP2.Connection(role: .server)
        let error = #expect(throws: HTTP2.Frame.Error.self) {
            try server.events([Byte](utf8: "GET / HTTP/1.1\r\n"))
        }
        #expect(error?.cause == .preface)
    }

    @Test
    func `the first frame is a SETTINGS frame`() throws {
        let client = try HTTP2.Connection(role: .client)
        #expect(try Self.ending(client, [Self.ping]) == .protocol)
        #expect(try Self.ending(client, [.settings(.acknowledgement)]) == .protocol)
    }

    private static let endings: [([HTTP2.Frame], HTTP2.Error.Code)] = [
        ([data(1)], .protocol),
        ([reset(1)], .protocol),
        ([.window(.init(stream: 1, increment: 1))], .protocol),
        ([headers(2)], .protocol),
        ([headers(1, .ended), reset(1), data(1)], .streamClosed),
        ([headers(5), headers(3)], .protocol),
        ([headers(5, .ended), reset(5), headers(5)], .streamClosed),
        ([headers(1), .promise(.init(stream: 1, promised: 2, fragment: []))], .protocol),
        ([.settings(.acknowledgement)], .protocol),
        ([.window(.init(stream: .connection, increment: 0x7FFF_FFFF))], .flowControl),
        ([headers(1), .window(.init(stream: 1, increment: 1)), setting(.initialWindowSize, 0x7FFF_FFFF)], .flowControl),
        ([.headers(.init(stream: 1, fragment: [Byte(bitPattern: 0x80)]))], .compression),
        ([goaway(1), goaway(3)], .protocol),
    ]

    @Test(arguments: endings)
    func `a server ends the connection`(frames: [HTTP2.Frame], code: HTTP2.Error.Code) throws {
        #expect(try Self.ending(Peer.connected().server, frames) == code)
    }

    @Test
    func `a client ends the connection when a server opens a stream or enables push`() throws {
        let client = try Peer.connected().client
        #expect(try Self.ending(client, [Self.headers(2)]) == .protocol)
        #expect(try Self.ending(client, [Self.setting(.enablePush, 1)]) == .protocol)
    }

    @Test
    func `a frame after the end of a stream is a stream error`() throws {
        var server = try Peer.connected().server
        let events = try server.events(Self.headers(1, .ended), Self.data(1), Self.data(1))
        #expect(events.count == 2)
        #expect(
            events.last
                == .refused(.init(scope: .stream(1), code: .streamClosed, cause: .state(.halfClosedRemote)))
        )
        #expect(try server.sent().last == .reset(.init(stream: 1, code: .streamClosed)))
    }

    @Test
    func `frames sent before a reset arrived are dropped and keep the field table`() throws {
        var peer = try Peer.connected()
        let one = try peer.client.open(.fields(("x-a", "b")))
        _ = try peer.toServer()
        try peer.server.reset(one, .cancel)
        try peer.client.send(.fields(("x-c", "d")), on: one, end: .ended)
        let fields = [IETF.RFC.`7541`.Field].fields(("x-c", "d"), ("x-a", "b"))
        let three = try peer.client.open(fields)
        let events = try peer.toServer()
        #expect(events.count == 1)
        guard case .headers(let headers) = events.first else { throw HTTP2.Connection.Error.role }
        #expect(headers.stream == three && headers.fields == fields)
    }

    @Test
    func `forgetting a reset keeps later streams of the peer`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.remembered = 0
        var peer = try Peer.connected(limits: limits)
        let one = try peer.client.open(.get)
        _ = try peer.toServer()
        for _ in 0..<4 {
            let pushed = try peer.server.promise(.get, on: one)
            try peer.server.reset(pushed, .cancel)
        }
        _ = try peer.client.open(.get)
        #expect(try peer.toServer().count == 1)
        #expect(peer.server.state(of: 3) == .open)
        try peer.server.reset(one, .cancel)
        #expect(try peer.server.events(Self.data(one)) == [])
    }

    @Test
    func `data waits for the window of the stream`() throws {
        var settings = HTTP2.Settings()
        settings.initialWindowSize = 10
        var peer = try Peer.connected(server: settings)
        let id = try peer.client.open(.get)
        var body = Self.bytes(15)[...]
        try peer.client.send(&body, on: id, end: .ended)
        #expect(body.count == 5)
        #expect(peer.client.sendingWindow(of: id)?.available == 0)
        #expect(peer.client.state(of: id) == .open)
        #expect(try peer.toServer().last == .data(.init(stream: id, bytes: Self.bytes(10))))
        try peer.server.credit(5, on: id)
        #expect(try peer.toClient() == [.window(id)])
        try peer.client.send(&body, on: id, end: .ended)
        #expect(body.isEmpty)
        #expect(try peer.toServer() == [.data(.init(stream: id, bytes: Self.bytes(5), end: .ended))])
    }

    @Test
    func `data waits for the window of the connection and an end needs none`() throws {
        var settings = HTTP2.Settings()
        settings.initialWindowSize = 100_000
        var peer = try Peer.connected(server: settings)
        let id = try peer.client.open(.get)
        var body = Self.bytes(70_000)[...]
        try peer.client.send(&body, on: id)
        #expect(body.count == 70_000 - 65_535)
        #expect(peer.client.sendingWindow(of: .connection)?.available == 0)
        #expect(try peer.toServer().count == 5)
        var none: ArraySlice<Byte> = []
        try peer.client.send(&none, on: id, end: .ended)
        #expect(try peer.toServer() == [.data(.init(stream: id, bytes: [], end: .ended))])
    }

    @Test
    func `a smaller initial window can make a window negative`() throws {
        var peer = try Peer.connected()
        let id = try peer.client.open(.get)
        var body = Self.bytes(100)[...]
        try peer.client.send(&body, on: id)
        _ = try peer.toServer()
        try peer.server.update([.init(identifier: .initialWindowSize, value: 40)])
        _ = try peer.toClient()
        #expect(peer.client.sendingWindow(of: id)?.available == -60)
        #expect(try peer.toServer() == [.acknowledged])
        #expect(peer.server.receivingWindow(of: id)?.available == -60)
        body = Self.bytes(1)[...]
        try peer.client.send(&body, on: id)
        #expect(body.count == 1)
    }

    @Test
    func `padding counts against the windows`() throws {
        var server = try Peer.connected().server
        _ = try server.events(Self.headers(1), Self.data(1, 4, padding: .init(rawValue: 5)))
        #expect(server.receivingWindow(of: 1)?.available == 65_525)
        #expect(server.receivingWindow(of: .connection)?.available == 65_525)
    }

    @Test
    func `data over the window of a stream is a stream error and over that of the connection ends it`() throws {
        var settings = HTTP2.Settings()
        settings.initialWindowSize = 3
        var small = try Peer.connected(server: settings).server
        #expect(
            try small.events(Self.headers(1), Self.data(1, 4)).last
                == .refused(.init(scope: .stream(1), code: .flowControl, cause: .window))
        )
        settings.initialWindowSize = 100_000
        let large = try Peer.connected(server: settings).server
        let full = Self.data(1, 16_384)
        #expect(try Self.ending(large, [Self.headers(1), full, full, full, full]) == .flowControl)
    }

    @Test
    func `dropped data is credited to the connection`() throws {
        var server = try Peer.connected().server
        _ = try server.events(Self.headers(1))
        try server.reset(1, .cancel)
        _ = server.takeOutput()
        for _ in 0..<10 {
            #expect(try server.events(Self.data(1, 16_384)) == [])
        }
        let credit = HTTP2.Frame.window(.init(stream: .connection, increment: 32_768))
        #expect(try server.sent() == Array(repeating: credit, count: 5))
    }

    @Test
    func `an oversize data frame is dropped while it arrives`() throws {
        var server = try Peer.connected().server
        var bytes: [Byte] = []
        for frame in [Self.headers(1), Self.data(1, 20_000), Self.headers(3)] {
            try HTTP2.Frame.Writer(maximum: .largest).write(frame, into: &bytes)
        }
        let first = try server.events(Array(bytes.prefix(1_000)))
        #expect(first.last == .refused(.init(scope: .stream(1), code: .frameSize, cause: .size)))
        #expect(try server.events(Array(bytes.dropFirst(1_000))).count == 1)
        #expect(server.state(of: 3) == .open)
    }

    @Test
    func `streams over the maximum are refused and may be tried again`() throws {
        var settings = HTTP2.Settings()
        settings.maximumConcurrentStreams = 1
        var peer = try Peer(server: settings)
        _ = try peer.client.open(.get)
        let three = try peer.client.open(.get)
        #expect(
            try peer.toServer().last
                == .refused(.init(scope: .stream(three), code: .refusedStream, cause: .concurrency))
        )
        #expect(try peer.toClient().contains(.reset(.init(stream: three, code: .refusedStream))))
        #expect(throws: HTTP2.Connection.Error.concurrency) { try peer.client.open(.get) }
    }

    private static let floods: [[HTTP2.Frame]] = [
        [headers(1), reset(1), headers(3), reset(3), headers(5), reset(5)],
        [headers(1, .ended), data(1), headers(3, .ended), data(3), headers(5, .ended), data(5)],
        [.settings(.values([])), .settings(.values([])), .settings(.values([]))],
        [ping, ping, ping],
        [headers(1), data(1, 0), data(1, 0), data(1, 0)],
    ]

    @Test(arguments: floods)
    func `a flood ends the connection`(flood: [HTTP2.Frame]) throws {
        var limits = HTTP2.Connection.Limits()
        limits.resets = 2
        limits.settings = 2
        limits.pings = 2
        limits.empties = 2
        #expect(try Self.ending(Peer.connected(limits: limits).server, flood) == .enhanceYourCalm)
    }

    @Test
    func `a new period starts the counts again`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.pings = 1
        var server = try Peer.connected(limits: limits).server
        #expect(try server.events(Self.ping, at: .seconds(1)) == [])
        #expect(try server.events(Self.ping, at: .seconds(31)) == [])
        #expect(throws: HTTP2.Frame.Error.self) { try server.events(Self.ping, at: .seconds(32)) }
    }

    @Test
    func `a ping is answered`() throws {
        var peer = try Peer.connected()
        try peer.client.ping(.init(rawValue: 9))
        #expect(try peer.toServer() == [])
        #expect(try peer.toClient() == [.pong(.init(rawValue: 9))])
    }

    @Test
    func `a promised stream carries a response`() throws {
        var peer = try Peer.connected()
        let one = try peer.client.open(.get, end: .ended)
        _ = try peer.toServer()
        let two = try peer.server.promise(.get, on: one)
        guard case .promise(let promise) = try peer.toClient().first else { throw HTTP2.Connection.Error.role }
        #expect(promise.stream == one && promise.promised == two && promise.fields == .get)
        #expect(peer.client.state(of: two) == .reservedRemote)
        #expect(peer.server.state(of: two) == .reservedLocal)
        try peer.server.send(.ok, on: two)
        _ = try peer.toClient()
        #expect(peer.client.state(of: two) == .halfClosedLocal)
        var body = Self.bytes(1)[...]
        try peer.server.send(&body, on: two, end: .ended)
        _ = try peer.toClient()
        #expect(peer.client.state(of: two) == .closed)
    }

    @Test
    func `a client that disabled push gets no promise`() throws {
        var settings = HTTP2.Settings()
        settings.push = .disabled
        var peer = try Peer.connected(client: settings)
        let one = try peer.client.open(.get)
        _ = try peer.toServer()
        #expect(throws: HTTP2.Connection.Error.push) { try peer.server.promise(.get, on: one) }
        let promise = HTTP2.Frame.promise(
            .init(stream: one, promised: 2, fragment: [IETF.RFC.`7541`.Field].get.block)
        )
        #expect(try Self.ending(peer.client, [promise]) == .protocol)
    }

    @Test
    func `a GOAWAY names the streams that were not processed`() throws {
        var peer = try Peer.connected()
        _ = try peer.client.open(.get)
        _ = try peer.toServer()
        let three = try peer.client.open(.get)
        try peer.server.goaway()
        let goaway = HTTP2.Frame.Goaway(last: 1, code: .none)
        #expect(try peer.toClient() == [.goaway(goaway, unprocessed: [three])])
        #expect(throws: HTTP2.Connection.Error.closing) { try peer.client.open(.get) }
        #expect(try peer.toServer() == [])
        #expect(peer.server.state(of: 1) == .open)
        try peer.server.send(.ok, on: 1, end: .ended)
        #expect(try peer.toClient().count == 1)
    }

    @Test
    func `a field list over the limit resets the stream alone`() throws {
        var limits = HTTP2.Connection.Limits()
        limits.fields = 100
        var peer = try Peer.connected(limits: limits)
        let id = try peer.client.open(.fields(("x-long", String(repeating: "a", count: 100))))
        #expect(
            try peer.toServer()
                == [.refused(.init(scope: .stream(id), code: .enhanceYourCalm, cause: .compression(.listSize)))]
        )
        _ = try peer.client.open(.fields(("x", "y")))
        #expect(try peer.toServer().count == 1)
    }

    @Test
    func `a caller cannot send what the state forbids`() throws {
        var peer = try Peer.connected()
        let id = try peer.client.open(.get, end: .ended)
        var body = Self.bytes(1)[...]
        #expect(throws: HTTP2.Connection.Error.state(.halfClosedLocal)) { try peer.client.send(&body, on: id) }
        #expect(throws: HTTP2.Connection.Error.state(.idle)) { try peer.client.reset(3, .cancel) }
        #expect(throws: HTTP2.Connection.Error.role) { try peer.server.open(.get) }
        #expect(throws: HTTP2.Connection.Error.window) { try peer.client.credit(0x7FFF_FFFF, on: id) }
    }
}
