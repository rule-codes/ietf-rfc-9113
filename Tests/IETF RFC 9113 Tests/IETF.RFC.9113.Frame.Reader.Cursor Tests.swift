import Byte
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Frame.Reader.Cursor Tests` {

    private static func bytes(_ numbers: [UInt8]) -> [Byte] {
        [Byte](bitPatterns: numbers)
    }

    @Test
    func `a stream of every kind of frame cut at every octet gives the same frames`() throws {
        let octets = try Sample.octets(Sample.frames)
        for cut in 0...octets.count {
            var intake = Intake()
            try intake.take(octets[..<cut])
            try intake.take(octets[cut...])
            #expect(intake.frames == Sample.frames, "cut at \(cut)")
            #expect(intake.pending.isEmpty)
        }
    }

    @Test
    func `a stream that arrives octet by octet gives the same frames`() throws {
        var intake = Intake()
        for octet in try Sample.octets(Sample.frames) {
            try intake.take([octet])
        }
        #expect(intake.frames == Sample.frames)
        #expect(intake.flowControlled == [9, 5, 3])
    }

    @Test
    func `data is given on as it arrives, counted once and ended last`() throws {
        var cursor = HTTP2.Frame.Reader.Cursor()
        let first = Self.bytes([0, 0, 6, 0, 0x09, 0, 0, 0, 1, 2, 0x61])
        let step = try #require(try cursor.read(first.span))
        #expect(step.count == 11)
        guard case .data(let part, _, let flow, let remaining)? = step.event else {
            Issue.record("no data")
            return
        }
        #expect(part == .data(stream: Sample.one, payload: 10..<11, end: .open, padding: nil))
        #expect(flow == 6)
        #expect(remaining == 2)
        let second = Self.bytes([0x62, 0x63])
        let last = try #require(try cursor.read(second.span))
        #expect(last.count == 2)
        guard case .data(let end, _, let none, let nothing)? = last.event else {
            Issue.record("no data")
            return
        }
        #expect(end == .data(stream: Sample.one, payload: 0..<2, end: .ended, padding: .init(rawValue: 2)))
        #expect(none == 0)
        #expect(nothing == 0)
        let padding = Self.bytes([0, 0])
        let passed = try #require(try cursor.read(padding.span))
        #expect(passed.count == 2)
        #expect(passed.event == nil)
    }

    @Test
    func `a payload is given as its positions in the octets read`() throws {
        let octets = try Sample.octets([
            .headers(.init(stream: Sample.one, fragment: Sample.text, padding: .init(rawValue: 2)))
        ])
        var cursor = HTTP2.Frame.Reader.Cursor()
        let step = try #require(try cursor.read(octets.span))
        guard case .part(let part, _)? = step.event else {
            Issue.record("no part")
            return
        }
        #expect(part.payload == 10..<15)
        #expect(Array(octets[part.payload]) == Sample.text)
        #expect(step.count == octets.count)
    }

    @Test
    func `a refused frame is passed over, however it arrives`() throws {
        var octets = Self.bytes([0, 0x40, 0x01, 0, 0, 0, 0, 0, 1])
        octets.append(contentsOf: repeatElement(Byte(bitPattern: 0), count: 16_385))
        let after = HTTP2.Frame.reset(.init(stream: Sample.one, code: .cancel))
        octets.append(contentsOf: try Sample.octets([after]))
        for size in [1000, 4096, octets.count] {
            var intake = Intake()
            var start = 0
            while start < octets.count {
                try intake.take(octets[start..<min(start + size, octets.count)])
                start += size
            }
            #expect(intake.refusals == [.refusing(Sample.one, .frameSize, .size)])
            #expect(intake.frames == [after])
        }
    }

    @Test
    func `padding over the payload ends the connection`() {
        var intake = Intake()
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .padding)) {
            try intake.take(Self.bytes([0, 0, 2, 0, 0x08, 0, 0, 0, 1, 2]))
        }
    }

    @Test(arguments: [0x01, 0x05] as [UInt8])
    func `padding over the payload of a field block ends the connection before the payload arrives`(kind: UInt8) {
        var intake = Intake()
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .padding)) {
            try intake.take(Self.bytes([0, 0, 20, kind, 0x0C, 0, 0, 0, 1, 20]))
        }
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .padding)) {
            var other = Intake()
            try other.take(Self.bytes([0, 0, 20, kind, 0x08, 0, 0, 0, 0, 20]))
        }
    }

    @Test
    func `a header is shown before its payload arrives, and not inside a payload`() throws {
        let data = Self.bytes([0, 0, 6, 0, 0, 0, 0, 0, 1, 0x61])
        var cursor = HTTP2.Frame.Reader.Cursor()
        let short = Self.bytes([0, 0, 6, 0, 0, 0, 0, 0])
        let none = cursor.header(in: short.span)
        #expect(none == nil)
        let shown = cursor.header(in: data.span)
        let header = try #require(shown)
        #expect(header.kind == .data)
        #expect(header.length.rawValue == 6)
        _ = try cursor.read(data.span)
        let inside = cursor.header(in: data.span)
        #expect(inside == nil)
    }

    @Test
    func `another maximum holds from the next frame on`() throws {
        var octets = Self.bytes([0, 0x40, 0x01, 0, 0, 0, 0, 0, 1])
        octets.append(contentsOf: repeatElement(Byte(bitPattern: 0), count: 16_385))
        var cursor = HTTP2.Frame.Reader.Cursor()
        cursor.reader = HTTP2.Frame.Reader(maximum: .largest)
        let first = try cursor.read(octets.span.extracting(0..<1_000))
        cursor.reader = HTTP2.Frame.Reader()
        #expect(first?.count == 1_000)
        let rest = try cursor.read(octets.span.extracting(1_000..<octets.count))
        #expect(rest?.count == octets.count - 1_000)
        guard case .refused? = try cursor.read(octets.span)?.event else {
            Issue.record("not refused")
            return
        }
    }

    @Test
    func `whose stream a promise names is the rule of the connection, and only stream 0 is refused`() throws {
        let odd = HTTP2.Frame.promise(.init(stream: Sample.one, promised: 3, fragment: Sample.text))
        var intake = Intake()
        try intake.take(try Sample.octets([odd]))
        #expect(intake.frames == [odd])
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .promised)) {
            try intake.take(Self.bytes([0, 0, 4, 5, 0x04, 0, 0, 0, 1, 0, 0, 0, 0]))
        }
    }

    @Test
    func `the preface is read as it arrives`() throws {
        var intake = Intake(HTTP2.Frame.Reader.Cursor(expecting: .preface))
        for octet in HTTP2.Connection.preface {
            try intake.take([octet])
        }
        try intake.take(try Sample.octets([.settings(.values([]))]))
        #expect(intake.events == ["preface"])
        #expect(intake.frames == [.settings(.values([]))])
    }

    @Test
    func `another preface ends the connection at its first wrong octet`() {
        var intake = Intake(HTTP2.Frame.Reader.Cursor(expecting: .preface))
        #expect(throws: HTTP2.Frame.Error.ending(.protocol, .preface)) {
            try intake.take(Self.bytes([0x50, 0x52, 0x58]))
        }
    }

    @Test(arguments: [0x0A, 0x0C] as [UInt8])
    func `a frame of another document keeps its kind, flags, stream and payload`(kind: UInt8) throws {
        let frame = HTTP2.Frame.unknown(
            .init(kind: .init(rawValue: kind), flags: .init(rawValue: 0x11), stream: .connection, bytes: Sample.text)
        )
        var intake = Intake()
        try intake.take(try Sample.octets([frame]))
        #expect(intake.frames == [frame])
    }
}
