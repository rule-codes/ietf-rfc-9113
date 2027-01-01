import Byte
import IETF_RFC_9113

struct Intake {

    var cursor: HTTP2.Frame.Reader.Cursor
    var pending: [Byte] = []
    var frames: [HTTP2.Frame] = []
    var events: [String] = []
    var data: [Byte] = []
    var flowControlled: [Int] = []
    var refusals: [HTTP2.Frame.Error] = []

    init(
        _ cursor: HTTP2.Frame.Reader.Cursor = HTTP2.Frame.Reader.Cursor()
    ) {
        self.cursor = cursor
    }

    mutating func take(_ chunk: some Swift.Sequence<Byte>) throws(HTTP2.Frame.Error) {
        pending.append(contentsOf: chunk)
        while let step = try cursor.read(pending.span) {
            if let event = step.event { receive(event) }
            pending.removeFirst(step.count)
        }
    }

    private mutating func receive(_ event: HTTP2.Frame.Reader.Cursor.Event) {
        switch event {
        case .preface:
            events.append("preface")

        case .data(let part, _, let flow, let remaining):
            if flow > 0 { flowControlled.append(flow) }
            data.append(contentsOf: pending[part.payload])
            guard remaining == 0 else { return }
            frames.append(HTTP2.Frame(part.map { _ in data }))
            data = []

        case .part(let part, _):
            frames.append(HTTP2.Frame(part.map { Array(pending[$0]) }))

        case .settings(let range, _):
            let octets = Array(pending[range])
            let starts = stride(from: 0, to: octets.count, by: HTTP2.Setting.count)
            frames.append(.settings(.values(starts.compactMap { HTTP2.Setting(octets.span.extracting(droppingFirst: $0)) })))

        case .frame(let frame, _):
            frames.append(frame)

        case .refused(let error, _):
            refusals.append(error)
        }
    }
}

enum Sample {

    static let one: HTTP2.Stream.ID = 1

    static let two: HTTP2.Stream.ID = 2

    static let text = [Byte](bitPatterns: [1, 2, 3, 4, 5] as [UInt8])

    static let priority = HTTP2.Stream.Priority(
        dependency: two,
        weight: .init(rawValue: 200),
        exclusivity: .exclusive
    )

    static let frames: [HTTP2.Frame] = [
        .data(.init(stream: one, bytes: text, padding: .init(rawValue: 3))),
        .data(.init(stream: one, bytes: text)),
        .data(.init(stream: one, bytes: [], end: .ended)),
        .data(.init(stream: one, bytes: [], padding: .init(rawValue: 2))),
        .headers(.init(stream: one, fragment: text, end: .ended, priority: priority, padding: .init(rawValue: 4))),
        .priority(.init(stream: one, priority: priority)),
        .reset(.init(stream: one, code: .cancel)),
        .settings(.values([.init(identifier: .enablePush, value: 0)])),
        .settings(.acknowledgement),
        .promise(.init(stream: one, promised: two, fragment: text, padding: .init(rawValue: 1))),
        .ping(.init(opaque: .init(rawValue: 0x0102_0304_0506_0708))),
        .goaway(.init(last: two, code: .enhanceYourCalm, debug: text)),
        .window(.init(stream: .connection, increment: 7)),
        .continuation(.init(stream: one, fragment: text)),
        .unknown(.init(kind: .init(rawValue: 0x20), flags: .init(rawValue: 2), stream: one, bytes: text)),
    ]

    static func octets(_ frames: [HTTP2.Frame]) throws(HTTP2.Frame.Error) -> [Byte] {
        var output: [Byte] = []
        for frame in frames {
            try HTTP2.Frame.Writer().write(frame, into: &output)
        }
        return output
    }
}
