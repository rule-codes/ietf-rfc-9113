public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Promise: Hashable, Sendable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let promised: IETF.RFC.`9113`.Stream.ID

        public let fragment: [Byte]

        public let completion: IETF.RFC.`9113`.Field.Block.Completion

        public let padding: Padding?

        public init(
            stream: IETF.RFC.`9113`.Stream.ID,
            promised: IETF.RFC.`9113`.Stream.ID,
            fragment: [Byte],
            completion: IETF.RFC.`9113`.Field.Block.Completion = .completed,
            padding: Padding? = nil
        ) {
            self.stream = stream
            self.promised = promised
            self.fragment = fragment
            self.completion = completion
            self.padding = padding
        }
    }
}
