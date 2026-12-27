public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Header: Hashable, Sendable {

        public let length: Size

        public let kind: Kind

        public let flags: Flag

        public let stream: IETF.RFC.`9113`.Stream.ID

        public init(length: Size, kind: Kind, flags: Flag, stream: IETF.RFC.`9113`.Stream.ID) {
            self.length = length
            self.kind = kind
            self.flags = flags
            self.stream = stream
        }
    }
}

extension IETF.RFC.`9113`.Frame.Header {

    public static var count: Int { 9 }

    public init?(_ bytes: borrowing Swift.Span<Byte>) {
        guard
            let first = bytes.word(at: 0),
            let flags = bytes.octet(at: 4),
            let stream = bytes.word(at: 5)
        else { return nil }
        self.init(
            length: IETF.RFC.`9113`.Frame.Size(discardingHigh: first >> 8),
            kind: IETF.RFC.`9113`.Frame.Kind(rawValue: UInt8(truncatingIfNeeded: first)),
            flags: IETF.RFC.`9113`.Frame.Flag(rawValue: flags.bitPattern),
            stream: IETF.RFC.`9113`.Stream.ID(discardingReserved: stream)
        )
    }

    func serialize(into output: inout [Byte]) {
        length.serialize(length: &output)
        kind.serialize(into: &output)
        flags.serialize(into: &output)
        stream.serialize(into: &output)
    }
}
