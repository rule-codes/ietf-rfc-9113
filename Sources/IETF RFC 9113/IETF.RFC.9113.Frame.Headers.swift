public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Headers: Hashable, Sendable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let fragment: [Byte]

        public let end: IETF.RFC.`9113`.Stream.End

        public let completion: IETF.RFC.`9113`.Field.Block.Completion

        public let priority: IETF.RFC.`9113`.Stream.Priority?

        public let padding: Padding?

        public init(
            stream: IETF.RFC.`9113`.Stream.ID,
            fragment: [Byte],
            end: IETF.RFC.`9113`.Stream.End = .open,
            completion: IETF.RFC.`9113`.Field.Block.Completion = .completed,
            priority: IETF.RFC.`9113`.Stream.Priority? = nil,
            padding: Padding? = nil
        ) {
            self.stream = stream
            self.fragment = fragment
            self.end = end
            self.completion = completion
            self.priority = priority
            self.padding = padding
        }
    }
}
