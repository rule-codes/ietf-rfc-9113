public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Ping: Hashable, Sendable {

        public let opaque: Opaque

        public let acknowledgement: Acknowledgement

        public init(opaque: Opaque, acknowledgement: Acknowledgement = .requested) {
            self.opaque = opaque
            self.acknowledgement = acknowledgement
        }
    }
}
