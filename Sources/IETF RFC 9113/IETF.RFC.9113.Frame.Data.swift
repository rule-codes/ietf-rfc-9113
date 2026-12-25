public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Data: Hashable, Sendable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let bytes: [Byte]

        public let end: IETF.RFC.`9113`.Stream.End

        public let padding: Padding?

        public init(
            stream: IETF.RFC.`9113`.Stream.ID,
            bytes: [Byte],
            end: IETF.RFC.`9113`.Stream.End = .open,
            padding: Padding? = nil
        ) {
            self.stream = stream
            self.bytes = bytes
            self.end = end
            self.padding = padding
        }
    }
}

extension IETF.RFC.`9113`.Frame.Data {

    public var size: Int {
        bytes.count + padding.size
    }
}
