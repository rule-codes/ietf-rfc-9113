public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Priority: Hashable, Sendable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let priority: IETF.RFC.`9113`.Stream.Priority

        public init(stream: IETF.RFC.`9113`.Stream.ID, priority: IETF.RFC.`9113`.Stream.Priority) {
            self.stream = stream
            self.priority = priority
        }
    }
}
