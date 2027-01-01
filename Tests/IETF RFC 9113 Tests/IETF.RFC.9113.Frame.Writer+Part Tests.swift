import Byte
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Frame.Writer+Part Tests` {

    private static let writer = HTTP2.Frame.Writer()

    @Test(arguments: Sample.frames)
    func `a part written from a sequence is the frame written`(frame: HTTP2.Frame) throws {
        guard let part = frame.part else { return }
        var output: [Byte] = []
        try Self.writer.write(part.map { AnySequence($0) }, into: &output)
        #expect(output == (try Sample.octets([frame])))
    }

    @Test(arguments: Sample.frames)
    func `a payload the caller appends has its length stated afterwards`(frame: HTTP2.Frame) throws {
        guard let part = frame.part else { return }
        var output = Sample.text
        let mark = try Self.writer.open(part.map { _ in () }, into: &output)
        for octet in part.payload {
            output.append(octet)
        }
        try Self.writer.close(mark, into: &output)
        #expect(output == Sample.text + (try Sample.octets([frame])))
    }

    @Test(arguments: Sample.frames)
    func `a payload of a known count is sent apart from its header`(frame: HTTP2.Frame) throws {
        guard let part = frame.part else { return }
        var output: [Byte] = []
        try Self.writer.announce(part.map(\.count), into: &output)
        output.append(contentsOf: part.payload)
        Self.writer.pad(part.padding, into: &output)
        #expect(output == (try Sample.octets([frame])))
    }

    @Test
    func `a frame over the maximum is removed again`() {
        var output = Sample.text
        let payload = repeatElement(Byte(bitPattern: 0), count: 16_385)
        let part = HTTP2.Frame.Part.data(stream: Sample.one, payload: payload, end: .open, padding: nil)
        #expect(throws: HTTP2.Frame.Error.ending(.frameSize, .size)) {
            try Self.writer.write(part, into: &output)
        }
        #expect(output == Sample.text)
    }

    @Test
    func `a count over the maximum is not announced`() {
        var output: [Byte] = []
        let part = HTTP2.Frame.Part.data(stream: Sample.one, payload: 16_384, end: .open, padding: .init(rawValue: 0))
        #expect(throws: HTTP2.Frame.Error.ending(.frameSize, .size)) {
            try Self.writer.announce(part, into: &output)
        }
        #expect(output.isEmpty)
    }

    @Test
    func `settings of any collection are written as the frame writes them`() throws {
        let settings: [HTTP2.Setting] = [
            .init(identifier: .maximumFrameSize, value: 16_384), .init(identifier: .enablePush, value: 0),
        ]
        var written: [Byte] = []
        try HTTP2.Frame.Writer().write(settings: settings.lazy.map { $0 }, into: &written)
        #expect(written == (try Sample.octets([.settings(.values(settings))])))
        #expect(throws: HTTP2.Frame.Error.self) {
            try HTTP2.Frame.Writer().write(settings: [.init(identifier: .enablePush, value: 2)], into: &written)
        }
    }
}
