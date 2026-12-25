internal import Byte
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
            guard open == nil else { throw .connection(.protocol, .interrupted) }
            return nil
        }
        if var block = open {
            guard case .continuation(let continuation) = frame, continuation.stream == block.start.stream else {
                throw .connection(.protocol, .interrupted)
            }
            guard block.count < continuations else { throw .connection(.enhanceYourCalm, .block) }
            block.count += 1
            try append(continuation.fragment, to: &block.fragment)
            return finish(block, continuation.completion)
        }
        switch frame {
        case .headers(let headers):
            return try begin(frame, headers.fragment, headers.completion)

        case .promise(let promise):
            return try begin(frame, promise.fragment, promise.completion)

        case .continuation:
            throw .connection(.protocol, .continuation)

        default:
            return nil
        }
    }

    private mutating func begin(
        _ start: IETF.RFC.`9113`.Frame,
        _ fragment: [Byte],
        _ completion: IETF.RFC.`9113`.Field.Block.Completion
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Field.Block? {
        var block = Open(start: start)
        try append(fragment, to: &block.fragment)
        return finish(block, completion)
    }

    private func append(_ fragment: [Byte], to block: inout [Byte]) throws(IETF.RFC.`9113`.Frame.Error) {
        guard fragment.count <= maximum.count - block.count else {
            throw .connection(.enhanceYourCalm, .block)
        }
        block.append(contentsOf: fragment)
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
        return IETF.RFC.`9113`.Field.Block(start: block.start, fragment: block.fragment)
    }
}
