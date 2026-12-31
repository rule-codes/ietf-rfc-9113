import Byte
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Frame.Reader Tests` {

    private static func read(
        _ numbers: [UInt8],
        maximum: HTTP2.Frame.Size = .initial
    ) throws(HTTP2.Frame.Error) -> HTTP2.Frame.Reading? {
        let bytes = [Byte](bitPatterns: numbers)
        return try HTTP2.Frame.Reader(maximum: maximum).read(bytes.span)
    }

    private static func frame(_ numbers: [UInt8]) throws -> HTTP2.Frame {
        let reading = try #require(try read(numbers))
        guard case .frame(let frame, _) = reading else {
            throw try #require(Self.refusal(reading))
        }
        return frame
    }

    private static func refusal(_ reading: HTTP2.Frame.Reading) -> HTTP2.Frame.Error? {
        guard case .refused(let error, _) = reading else { return nil }
        return error
    }

    private static let one = HTTP2.Stream.ID(rawValue: 1)!

    @Test(
        arguments: [
            [], [0, 0, 4, 8, 0, 0, 0, 0], [0, 0, 4, 8, 0, 0, 0, 0, 1], [0, 0, 4, 8, 0, 0, 0, 0, 1, 0, 0, 0],
        ] as [[UInt8]]
    )
    func `a frame that has not arrived whole is not read`(numbers: [UInt8]) throws {
        #expect(try Self.read(numbers) == nil)
    }

    @Test
    func `data loses its padding and keeps its end of stream`() throws {
        let frame = try Self.frame([0, 0, 5, 0, 0x09, 0, 0, 0, 1, 2, 0x68, 0x69, 0, 0])
        let expected = HTTP2.Frame.Data(
            stream: Self.one,
            bytes: [Byte](bitPatterns: [0x68, 0x69] as [UInt8]),
            end: .ended,
            padding: .init(rawValue: 2)
        )
        #expect(frame == .data(expected))
    }

    @Test
    func `headers give the priority signal and the fragment`() throws {
        let frame = try Self.frame([0, 0, 6, 1, 0x24, 0, 0, 0, 1, 0x80, 0, 0, 3, 15, 0x82])
        let priority = HTTP2.Stream.Priority(
            dependency: try #require(.init(rawValue: 3)),
            weight: .init(rawValue: 15),
            exclusivity: .exclusive
        )
        let expected = HTTP2.Frame.Headers(
            stream: Self.one,
            fragment: [Byte](bitPatterns: [0x82] as [UInt8]),
            priority: priority
        )
        #expect(frame == .headers(expected))
    }

    @Test
    func `the reserved bit of a stream identifier is ignored`() throws {
        let frame = try Self.frame([0, 0, 4, 8, 0, 0x80, 0, 0, 1, 0x80, 0, 0, 10])
        let expected = HTTP2.Frame.Window(stream: Self.one, increment: try #require(.init(rawValue: 10)))
        #expect(frame == .window(expected))
    }

    @Test
    func `an unknown kind is kept for the caller to discard`() throws {
        let frame = try Self.frame([0, 0, 1, 0xEE, 0xFF, 0, 0, 0, 0, 7])
        #expect(frame.kind == .init(rawValue: 0xEE))
        #expect(frame.kind.name == nil)
    }

    @Test(
        arguments: [
            ([0, 0, 0, 0, 0, 0, 0, 0, 0], HTTP2.Error.Code.protocol),
            ([0, 0, 0, 1, 0, 0, 0, 0, 0], .protocol),
            ([0, 0, 5, 2, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0], .protocol),
            ([0, 0, 4, 3, 0, 0, 0, 0, 0, 0, 0, 0, 8], .protocol),
            ([0, 0, 0, 4, 0, 0, 0, 0, 1], .protocol),
            ([0, 0, 8, 6, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0], .protocol),
            ([0, 0, 8, 7, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0], .protocol),
            ([0, 0, 0, 9, 0, 0, 0, 0, 0], .protocol),
            ([0, 0, 2, 0, 0x08, 0, 0, 0, 1, 2, 0], .protocol),
            ([0, 0, 2, 1, 0x08, 0, 0, 0, 1, 2, 0], .protocol),
            ([0, 0, 4, 5, 0x04, 0, 0, 0, 1, 0, 0, 0, 0], .protocol),
            ([0, 0, 4, 5, 0x04, 0, 0, 0, 1, 0, 0, 0, 3], .protocol),
            ([0, 0, 3, 5, 0x04, 0, 0, 0, 1, 0, 0, 2], .frameSize),
            ([0, 0, 0, 1, 0x08, 0, 0, 0, 1], .frameSize),
            ([0, 0, 4, 1, 0x20, 0, 0, 0, 1, 0, 0, 0, 0], .frameSize),
            ([0, 0, 3, 3, 0, 0, 0, 0, 1, 0, 0, 0], .frameSize),
            ([0, 0, 6, 4, 0x01, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0], .frameSize),
            ([0, 0, 1, 4, 0, 0, 0, 0, 0, 0], .frameSize),
            ([0, 0, 7, 6, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], .frameSize),
            ([0, 0, 4, 7, 0, 0, 0, 0, 0, 0, 0, 0, 0], .frameSize),
            ([0, 0, 3, 8, 0, 0, 0, 0, 1, 0, 0, 1], .frameSize),
            ([0, 0, 4, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0], .protocol),
            ([0, 0, 6, 4, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 2], .protocol),
            ([0, 0, 6, 4, 0, 0, 0, 0, 0, 0, 4, 0x80, 0, 0, 0], .flowControl),
            ([0, 0, 6, 4, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0x3F, 0xFF], .protocol),
            ([0, 0, 6, 4, 0, 0, 0, 0, 0, 0, 5, 0x01, 0, 0, 0], .protocol),
        ] as [([UInt8], HTTP2.Error.Code)]
    )
    func `a connection error carries the code of the document`(numbers: [UInt8], code: HTTP2.Error.Code) {
        let error = #expect(throws: HTTP2.Frame.Error.self) { try Self.read(numbers) }
        #expect(error?.scope == .connection)
        #expect(error?.code == code)
    }

    @Test(
        arguments: [
            ([0, 0, 4, 2, 0, 0, 0, 0, 1, 0, 0, 0, 3], HTTP2.Error.Code.frameSize),
            ([0, 0, 6, 2, 0, 0, 0, 0, 1, 0, 0, 0, 3, 0, 0], .frameSize),
            ([0, 0, 4, 8, 0, 0, 0, 0, 1, 0, 0, 0, 0], .protocol),
            ([0, 0, 0, 0, 0x08, 0, 0, 0, 1], .frameSize),
        ] as [([UInt8], HTTP2.Error.Code)]
    )
    func `a stream error refuses one frame and says how long it is`(
        numbers: [UInt8],
        code: HTTP2.Error.Code
    ) throws {
        let reading = try #require(try Self.read(numbers))
        let error = Self.refusal(reading)
        #expect(error?.scope == .stream(Self.one))
        #expect(error?.code == code)
        #expect(reading.count == numbers.count)
    }

    @Test(arguments: [1, 3, 4, 5, 6, 7, 8, 9] as [UInt8])
    func `a frame over the maximum that bears on the connection ends it before its payload`(kind: UInt8) {
        let error = #expect(throws: HTTP2.Frame.Error.self) {
            try Self.read([0, 0x40, 0x01, kind, 0, 0, 0, 0, 1])
        }
        #expect(error?.scope == .connection)
        #expect(error?.code == .frameSize)
    }

    @Test
    func `data over the maximum is a stream error before its payload arrives`() throws {
        let reading = try #require(try Self.read([0, 0x40, 0x01, 0, 0, 0, 0, 0, 1]))
        #expect(Self.refusal(reading)?.scope == .stream(Self.one))
        #expect(Self.refusal(reading)?.code == .frameSize)
        #expect(reading.count == 9 + 16_385)
    }

    @Test
    func `a larger maximum lets the same frame wait for its payload`() throws {
        let maximum = try #require(HTTP2.Frame.Size(rawValue: 16_385))
        #expect(try Self.read([0, 0x40, 0x01, 0, 0, 0, 0, 0, 1], maximum: maximum) == nil)
    }

    @Test
    func `a promise needs a stream`() {
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .identifier)) {
            try Self.read([0, 0, 4, 5, 0x04, 0, 0, 0, 0, 0, 0, 0, 2])
        }
    }

    @Test
    func `a promise may go on in a continuation`() throws {
        let promise = HTTP2.Frame.Promise(stream: Self.one, promised: 2, fragment: [], completion: .continued)
        #expect(try Self.frame([0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 0, 0, 2]) == .promise(promise))
    }

    @Test
    func `padding may fill the whole payload`() throws {
        let data = HTTP2.Frame.Data(stream: Self.one, bytes: [], padding: .init(rawValue: 2))
        #expect(try Self.frame([0, 0, 3, 0, 0x08, 0, 0, 0, 1, 2, 0, 0]) == .data(data))
    }

    @Test
    func `a length over 24 bits is no frame size`() {
        #expect(HTTP2.Frame.Size(rawValue: 0x00FF_FFFF) == .largest)
        #expect(HTTP2.Frame.Size(rawValue: 0x0100_0000) == nil)
        #expect(HTTP2.Stream.ID(rawValue: 0x7FFF_FFFF) == .largest)
        #expect(HTTP2.Stream.ID(rawValue: 0x8000_0000) == nil)
        #expect(HTTP2.Frame.Window.Increment(rawValue: 0) == nil)
        #expect(HTTP2.Frame.Window.Increment(rawValue: 0x8000_0000) == nil)
    }

    @Test(arguments: Sample.frames)
    func `the reader of whole frames gives what the cursor gives`(frame: HTTP2.Frame) throws {
        let octets = try Sample.octets([frame])
        let reading = try #require(try HTTP2.Frame.Reader().read(octets.span))
        var intake = Intake()
        try intake.take(octets)
        guard case .frame(let whole, _) = reading else {
            Issue.record("refused")
            return
        }
        #expect(intake.frames == [whole])
    }
}
