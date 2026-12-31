public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Field.Block {

    public struct Assembly: Hashable, Sendable {

        public let maximum: IETF.RFC.`9113`.Frame.Size

        public let continuations: UInt16

        private(set) var open: Open?

        public init(maximum: IETF.RFC.`9113`.Frame.Size = .initial, continuations: UInt16 = 32) {
            self.maximum = maximum
            self.continuations = continuations
            self.open = nil
        }
    }
}

extension IETF.RFC.`9113`.Field.Block.Assembly {

    public var isOpen: Bool {
        open != nil
    }

    public mutating func accept(
        _ reading: IETF.RFC.`9113`.Frame.Reading
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Field.Block? {
        guard case .frame(let frame, _) = reading else {
            try uninterrupted()
            return nil
        }
        switch frame {
        case .headers(let headers):
            try uninterrupted()
            return try begin(frame, headers.fragment, headers.completion)

        case .promise(let promise):
            try uninterrupted()
            return try begin(frame, promise.fragment, promise.completion)

        case .continuation(let continuation):
            var block = try resumed(on: continuation.stream)
            guard case .frame(let start, var fragment) = block.start else {
                throw .connection(.internal, .continuation)
            }
            try admit(continuation.fragment.count, into: &block)
            open = nil
            fragment.append(contentsOf: continuation.fragment)
            block.start = .frame(start, fragment: fragment)
            return finish(block, continuation.completion)

        default:
            try uninterrupted()
            return nil
        }
    }

    public mutating func accept<Buffer: RangeReplaceableCollection<Byte>>(
        _ event: IETF.RFC.`9113`.Frame.Reader.Cursor.Event,
        in bytes: borrowing Swift.Span<Byte>,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Frame.Part<Swift.Range<Int>>? {
        guard case .part(let part, _) = event else {
            if case .preface = event { return nil }
            try uninterrupted()
            return nil
        }
        switch part {
        case .headers(_, let fragment, _, let completion, _, _),
            .promise(_, _, let fragment, let completion, _):
            try uninterrupted()
            var block = Open(start: .part(part, offset: buffer.count), count: 0, continuations: 0)
            try admit(fragment.count, into: &block)
            for position in fragment {
                buffer.append(bytes[position])
            }
            return finish(block, completion, in: buffer.count)

        case .continuation(let stream, let fragment, let completion):
            var block = try resumed(on: stream)
            try admit(fragment.count, into: &block)
            for position in fragment {
                buffer.append(bytes[position])
            }
            return finish(block, completion, in: buffer.count)

        case .data, .goaway, .unknown:
            try uninterrupted()
            return nil
        }
    }

    private func uninterrupted() throws(IETF.RFC.`9113`.Frame.Error) {
        guard open == nil else { throw .connection(.protocol, .interrupted) }
    }

    private func resumed(
        on stream: IETF.RFC.`9113`.Stream.ID
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Open {
        guard var block = open else { throw .connection(.protocol, .continuation) }
        let started =
            switch block.start {
            case .frame(let frame, _): frame.stream
            case .part(let part, _): part.stream
            }
        guard stream == started else { throw .connection(.protocol, .interrupted) }
        guard block.continuations < continuations else { throw .connection(.enhanceYourCalm, .block) }
        block.continuations += 1
        return block
    }

    private func admit(_ count: Int, into block: inout Open) throws(IETF.RFC.`9113`.Frame.Error) {
        guard count <= maximum.count - block.count else { throw .connection(.enhanceYourCalm, .block) }
        block.count += count
    }

    private mutating func begin(
        _ start: IETF.RFC.`9113`.Frame,
        _ fragment: [Byte],
        _ completion: IETF.RFC.`9113`.Field.Block.Completion
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Field.Block? {
        var block = Open(start: .frame(start, fragment: fragment), count: 0, continuations: 0)
        try admit(fragment.count, into: &block)
        return finish(block, completion)
    }

    private mutating func finish(
        _ block: Open,
        _ completion: IETF.RFC.`9113`.Field.Block.Completion
    ) -> IETF.RFC.`9113`.Field.Block? {
        guard completion == .completed else {
            open = block
            return nil
        }
        open = nil
        guard case .frame(let start, let fragment) = block.start else { return nil }
        return IETF.RFC.`9113`.Field.Block(start: start, fragment: fragment)
    }

    private mutating func finish(
        _ block: Open,
        _ completion: IETF.RFC.`9113`.Field.Block.Completion,
        in end: Int
    ) -> IETF.RFC.`9113`.Frame.Part<Swift.Range<Int>>? {
        guard completion == .completed else {
            open = block
            return nil
        }
        open = nil
        guard case .part(let start, let offset) = block.start else { return nil }
        return switch start {
        case .headers(let stream, _, let ending, _, let priority, let padding):
            .headers(
                stream: stream,
                fragment: offset..<end,
                end: ending,
                completion: .completed,
                priority: priority,
                padding: padding
            )

        case .promise(let stream, let promised, _, _, let padding):
            .promise(
                stream: stream,
                promised: promised,
                fragment: offset..<end,
                completion: .completed,
                padding: padding
            )

        case .data, .continuation, .goaway, .unknown:
            nil
        }
    }
}
