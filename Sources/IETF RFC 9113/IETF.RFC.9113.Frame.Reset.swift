public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Reset: Hashable, Sendable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let code: IETF.RFC.`9113`.Error.Code

        public init(stream: IETF.RFC.`9113`.Stream.ID, code: IETF.RFC.`9113`.Error.Code) {
            self.stream = stream
            self.code = code
        }
    }
}
