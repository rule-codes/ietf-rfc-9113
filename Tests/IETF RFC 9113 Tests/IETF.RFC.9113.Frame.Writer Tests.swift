import Byte
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Frame.Writer Tests` {

    private static let one = HTTP2.Stream.ID(rawValue: 1)!

    private static let two = HTTP2.Stream.ID(rawValue: 2)!

    private static let text = [Byte](bitPatterns: [1, 2, 3] as [UInt8])

    private static let priority = HTTP2.Stream.Priority(
        dependency: two,
        weight: .init(rawValue: 200),
        exclusivity: .shared
    )

    private static let frames: [HTTP2.Frame] = [
        .data(.init(stream: one, bytes: text)),
        .data(.init(stream: one, bytes: [], end: .ended, padding: .init(rawValue: 0))),
        .headers(.init(stream: one, fragment: text, completion: .continued)),
        .headers(.init(stream: one, fragment: text, end: .ended, priority: priority, padding: .init(rawValue: 255))),
        .priority(.init(stream: one, priority: priority)),
        .reset(.init(stream: one, code: .cancel)),
        .settings(.values([.init(identifier: .enablePush, value: 0), .init(identifier: .init(rawValue: 8), value: 1)])),
        .settings(.values([])),
        .settings(.acknowledgement),
        .promise(.init(stream: one, promised: two, fragment: text, padding: .init(rawValue: 1))),
        .ping(.init(opaque: .init(rawValue: 0x0102_0304_0506_0708))),
        .ping(.init(opaque: .init(rawValue: 9), acknowledgement: .acknowledged)),
        .goaway(.init(last: two, code: .enhanceYourCalm, debug: text)),
        .window(.init(stream: .connection, increment: .init(rawValue: 0x7FFF_FFFF)!)),
        .continuation(.init(stream: one, fragment: text)),
        .unknown(.init(kind: .init(rawValue: 0x20), flags: .init(rawValue: 0x02), stream: one, bytes: text)),
    ]

    @Test(arguments: frames)
    func `a written frame reads back as it was`(frame: HTTP2.Frame) throws {
        var output: [Byte] = []
        try HTTP2.Frame.Writer().write(frame, into: &output)
        let reading = try #require(try HTTP2.Frame.Reader().read(output.span))
        #expect(reading.count == output.count)
        guard case .frame(let read, _) = reading else {
            Issue.record("refused")
            return
        }
        #expect(read == frame)
    }

    @Test
    func `a ping is written octet for octet`() throws {
        var output: [Byte] = []
        try HTTP2.Frame.Writer().write(
            .ping(.init(opaque: .init(rawValue: 0x0102_0304_0506_0708), acknowledgement: .acknowledged)),
            into: &output
        )
        #expect(output == [Byte](bitPatterns: [0, 0, 8, 6, 1, 0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8] as [UInt8]))
    }

    @Test(
        arguments: [
            (.data(.init(stream: .connection, bytes: [])), HTTP2.Error.Code.protocol),
            (.promise(.init(stream: one, promised: .connection, fragment: [])), .protocol),
            (.settings(.values([.init(identifier: .initialWindowSize, value: .max)])), .flowControl),
            (.data(.init(stream: one, bytes: [Byte](repeating: Byte(bitPattern: 0), count: 16_385))), .frameSize),
            (.unknown(.init(kind: .data, flags: [], stream: one, bytes: [])), .internal),
        ] as [(HTTP2.Frame, HTTP2.Error.Code)]
    )
    func `a frame the document forbids is not written`(frame: HTTP2.Frame, code: HTTP2.Error.Code) {
        var output: [Byte] = []
        let error = #expect(throws: HTTP2.Frame.Error.self) {
            try HTTP2.Frame.Writer().write(frame, into: &output)
        }
        #expect(error?.code == code)
        #expect(output.isEmpty)
    }

    private static let layouts: [(HTTP2.Frame, [UInt8])] = [
        (.data(.init(stream: one, bytes: text, end: .ended, padding: .init(rawValue: 2))), [0, 0, 6, 0, 0x09, 0, 0, 0, 1, 2, 1, 2, 3, 0, 0]),
        (
            .headers(.init(stream: one, fragment: text, end: .ended, priority: priority, padding: .init(rawValue: 1))),
            [0, 0, 10, 1, 0x2D, 0, 0, 0, 1, 1, 0, 0, 0, 2, 200, 1, 2, 3, 0]
        ),
        (.headers(.init(stream: one, fragment: text, completion: .continued)), [0, 0, 3, 1, 0, 0, 0, 0, 1, 1, 2, 3]),
        (
            .priority(.init(stream: one, priority: .init(dependency: two, weight: .init(rawValue: 3), exclusivity: .exclusive))),
            [0, 0, 5, 2, 0, 0, 0, 0, 1, 0x80, 0, 0, 2, 3]
        ),
        (.reset(.init(stream: one, code: .cancel)), [0, 0, 4, 3, 0, 0, 0, 0, 1, 0, 0, 0, 8]),
        (.settings(.values([.init(identifier: .initialWindowSize, value: 0x0102_0304)])), [0, 0, 6, 4, 0, 0, 0, 0, 0, 0, 4, 1, 2, 3, 4]),
        (.settings(.acknowledgement), [0, 0, 0, 4, 1, 0, 0, 0, 0]),
        (
            .promise(.init(stream: one, promised: two, fragment: text, padding: .init(rawValue: 1))),
            [0, 0, 9, 5, 0x0C, 0, 0, 0, 1, 1, 0, 0, 0, 2, 1, 2, 3, 0]
        ),
        (.goaway(.init(last: two, code: .flowControl, debug: text)), [0, 0, 11, 7, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 3, 1, 2, 3]),
        (.window(.init(stream: one, increment: .init(rawValue: 0x0102_0304)!)), [0, 0, 4, 8, 0, 0, 0, 0, 1, 1, 2, 3, 4]),
        (.continuation(.init(stream: one, fragment: text)), [0, 0, 3, 9, 4, 0, 0, 0, 1, 1, 2, 3]),
        (.unknown(.init(kind: .init(rawValue: 0x20), flags: .init(rawValue: 2), stream: one, bytes: text)), [0, 0, 3, 0x20, 2, 0, 0, 0, 1, 1, 2, 3]),
    ]

    @Test(arguments: layouts)
    func `each frame has the layout of section 6`(frame: HTTP2.Frame, octets: [UInt8]) throws {
        var output: [Byte] = []
        try HTTP2.Frame.Writer().write(frame, into: &output)
        #expect(output == [Byte](bitPatterns: octets))
    }

    @Test
    func `a promise needs a stream`() {
        var output: [Byte] = []
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .identifier)) {
            try HTTP2.Frame.Writer().write(.pushed(2, on: .connection), into: &output)
        }
    }
}
