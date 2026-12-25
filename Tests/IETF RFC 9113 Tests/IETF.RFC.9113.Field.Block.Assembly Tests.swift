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
}
