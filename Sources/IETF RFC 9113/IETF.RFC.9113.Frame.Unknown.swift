public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Unknown: Hashable, Sendable {

        public let kind: Kind

        public let flags: Flag

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let bytes: [Byte]

        public init(kind: Kind, flags: Flag, stream: IETF.RFC.`9113`.Stream.ID, bytes: [Byte]) {
            self.kind = kind
            self.flags = flags
            self.stream = stream
            self.bytes = bytes
        }
    }
}
