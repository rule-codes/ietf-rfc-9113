public import IETF_RFC

extension IETF.RFC.`9113`.Stream {

    @frozen public struct ID: RawRepresentable, Hashable {

        public let rawValue: UInt32

        public init?(rawValue: UInt32) {
            guard rawValue <= 0x7FFF_FFFF else { return nil }
            self.rawValue = rawValue
        }

        @inlinable
        init(discardingReserved word: UInt32) {
            self.rawValue = word & 0x7FFF_FFFF
        }
    }
}

extension IETF.RFC.`9113`.Stream.ID {

    @inlinable
    public static var connection: Self { Self(discardingReserved: 0) }

    public static var largest: Self { Self(discardingReserved: 0x7FFF_FFFF) }

    static var one: Self { Self(discardingReserved: 1) }

    static var two: Self { Self(discardingReserved: 2) }

    var previous: Self? {
        rawValue > 2 ? Self(discardingReserved: rawValue - 2) : nil
    }

    var next: Self? {
        rawValue <= 0x7FFF_FFFD ? Self(discardingReserved: rawValue + 2) : nil
    }
}

extension IETF.RFC.`9113`.Stream.ID: Comparable {

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
