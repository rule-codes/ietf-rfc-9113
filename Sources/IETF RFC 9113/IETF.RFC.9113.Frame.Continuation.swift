public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Continuation: Hashable, Sendable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let fragment: [Byte]

        public let completion: IETF.RFC.`9113`.Field.Block.Completion

        public init(
            stream: IETF.RFC.`9113`.Stream.ID,
            fragment: [Byte],
            completion: IETF.RFC.`9113`.Field.Block.Completion = .completed
        ) {
            self.stream = stream
            self.fragment = fragment
            self.completion = completion
        }
    }
}
