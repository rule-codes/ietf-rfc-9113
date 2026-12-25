public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Window: Hashable, Sendable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let increment: Increment

        public init(stream: IETF.RFC.`9113`.Stream.ID, increment: Increment) {
            self.stream = stream
            self.increment = increment
        }
    }
}
