import Byte
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Field.Block.Assembly Tests` {

    private static let one = HTTP2.Stream.ID(rawValue: 1)!

    private static let three = HTTP2.Stream.ID(rawValue: 3)!

    private static func reading(_ frame: HTTP2.Frame) throws -> HTTP2.Frame.Reading {
        var output: [Byte] = []
        try HTTP2.Frame.Writer().write(frame, into: &output)
        return try #require(try HTTP2.Frame.Reader().read(output.span))
    }

    private static func bytes(_ numbers: [UInt8]) -> [Byte] {
        [Byte](bitPatterns: numbers)
    }

    private static let start = HTTP2.Frame.headers(
        .init(stream: one, fragment: bytes([1]), completion: .continued)
    )

    @Test
    func `a field block is the fragments in order`() throws {
        var assembly = HTTP2.Field.Block.Assembly()
        #expect(try assembly.accept(Self.reading(Self.start)) == nil)
        #expect(assembly.isOpen)
        let middle = HTTP2.Frame.continuation(
            .init(stream: Self.one, fragment: Self.bytes([2]), completion: .continued)
        )
        #expect(try assembly.accept(Self.reading(middle)) == nil)
        let last = HTTP2.Frame.continuation(.init(stream: Self.one, fragment: Self.bytes([3])))
        let block = try #require(try assembly.accept(Self.reading(last)))
        #expect(block.fragment == Self.bytes([1, 2, 3]))
        #expect(block.start == Self.start)
        #expect(!assembly.isOpen)
    }

    @Test(
        arguments: [
            .data(.init(stream: one, bytes: [])),
            .continuation(.init(stream: three, fragment: [])),
            .unknown(.init(kind: .init(rawValue: 0x20), flags: [], stream: one, bytes: [])),
        ] as [HTTP2.Frame]
    )
    func `any other frame inside a field block ends the connection`(frame: HTTP2.Frame) throws {
        var assembly = HTTP2.Field.Block.Assembly()
        _ = try assembly.accept(Self.reading(Self.start))
        let reading = try Self.reading(frame)
        let error = #expect(throws: HTTP2.Frame.Error.self) { try assembly.accept(reading) }
        #expect(error?.code == .protocol)
    }

    @Test
    func `a continuation with no field block open ends the connection`() throws {
        var assembly = HTTP2.Field.Block.Assembly()
        let reading = try Self.reading(.continuation(.init(stream: Self.one, fragment: [])))
        let error = #expect(throws: HTTP2.Frame.Error.self) { try assembly.accept(reading) }
        #expect(error?.code == .protocol)
    }

    @Test
    func `a field block over the maximum ends the connection`() throws {
        var assembly = HTTP2.Field.Block.Assembly(maximum: try #require(.init(rawValue: 1)))
        _ = try assembly.accept(Self.reading(Self.start))
        let reading = try Self.reading(.continuation(.init(stream: Self.one, fragment: Self.bytes([2]))))
        let error = #expect(throws: HTTP2.Frame.Error.self) { try assembly.accept(reading) }
        #expect(error?.code == .enhanceYourCalm)
    }

    @Test
    func `too many empty continuations end the connection`() throws {
        var assembly = HTTP2.Field.Block.Assembly(continuations: 2)
        _ = try assembly.accept(Self.reading(Self.start))
        let empty = try Self.reading(
            .continuation(.init(stream: Self.one, fragment: [], completion: .continued))
        )
        #expect(try assembly.accept(empty) == nil)
        #expect(try assembly.accept(empty) == nil)
        let error = #expect(throws: HTTP2.Frame.Error.self) { try assembly.accept(empty) }
        #expect(error?.code == .enhanceYourCalm)
    }

    private static func join(
        _ frames: [HTTP2.Frame],
        _ assembly: HTTP2.Field.Block.Assembly = HTTP2.Field.Block.Assembly(),
        into buffer: inout [Byte]
    ) throws(HTTP2.Frame.Error) -> HTTP2.Frame.Part<Range<Int>>? {
        var assembly = assembly
        var cursor = HTTP2.Frame.Reader.Cursor()
        var pending = try Sample.octets(frames)
        var block: HTTP2.Frame.Part<Range<Int>>?
        while let step = try cursor.read(pending.span) {
            if let event = step.event, let whole = try assembly.accept(event, in: pending.span, into: &buffer) {
                block = whole
            }
            pending.removeFirst(step.count)
        }
        return block
    }

    private static let opening = HTTP2.Frame.headers(
        .init(
            stream: Sample.one,
            fragment: Sample.text,
            end: .ended,
            completion: .continued,
            priority: Sample.priority,
            padding: .init(rawValue: 3)
        )
    )

    private static func rest(_ stream: HTTP2.Stream.ID = Sample.one) -> HTTP2.Frame {
        .continuation(.init(stream: stream, fragment: Sample.text))
    }

    @Test
    func `a block is joined in the buffer of the caller, with the first frame's fields`() throws {
        var buffer = Sample.text
        let block = try Self.join([Self.opening, Self.rest()], into: &buffer)
        #expect(
            block
                == .headers(
                    stream: Sample.one,
                    fragment: 5..<15,
                    end: .ended,
                    completion: .completed,
                    priority: Sample.priority,
                    padding: .init(rawValue: 3)
                )
        )
        #expect(buffer == Sample.text + Sample.text + Sample.text)
    }

    @Test
    func `the maximum holds in the buffer of the caller`() throws {
        let maximum = try #require(HTTP2.Frame.Size(rawValue: 9))
        var buffer: [Byte] = []
        #expect(throws: HTTP2.Frame.Error.ending(.enhanceYourCalm, .block)) {
            try Self.join([Self.opening, Self.rest()], .init(maximum: maximum), into: &buffer)
        }
        #expect(buffer == Sample.text)
    }

    @Test
    func `the count of continuations holds in the buffer of the caller`() {
        var buffer: [Byte] = []
        #expect(throws: HTTP2.Frame.Error.ending(.enhanceYourCalm, .block)) {
            try Self.join([Self.opening, Self.rest()], .init(continuations: 0), into: &buffer)
        }
    }

    @Test(arguments: [rest(Sample.two), .data(.init(stream: Sample.one, bytes: [])), .settings(.acknowledgement)])
    func `another frame inside a block ends the connection`(frame: HTTP2.Frame) {
        var buffer: [Byte] = []
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .interrupted)) {
            try Self.join([Self.opening, frame], into: &buffer)
        }
    }
}
