public import IETF_RFC

extension IETF.RFC.`9113`.Stream {

    @frozen public struct ID: RawRepresentable, Hashable, Sendable {

        public let rawValue: UInt32

        public init?(rawValue: UInt32) {
            guard rawValue <= 0x7FFF_FFFF else { return nil }
            self.rawValue = rawValue
        }

        init(discardingReserved word: UInt32) {
            self.rawValue = word & 0x7FFF_FFFF
        }
    }
}

extension IETF.RFC.`9113`.Stream.ID {

    public static var connection: Self { Self(discardingReserved: 0) }
}
