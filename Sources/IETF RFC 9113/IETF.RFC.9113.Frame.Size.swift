public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Size: RawRepresentable, Hashable {

        public let rawValue: UInt32

        public init?(rawValue: UInt32) {
            guard rawValue <= 0x00FF_FFFF else { return nil }
            self.rawValue = rawValue
        }

        @inlinable
        init(discardingHigh word: UInt32) {
            self.rawValue = word & 0x00FF_FFFF
        }
    }
}

extension IETF.RFC.`9113`.Frame.Size: Comparable {

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

extension IETF.RFC.`9113`.Frame.Size {

    @inlinable
    static var empty: Self { Self(discardingHigh: 0) }

    public static var initial: Self { Self(discardingHigh: 16_384) }

    public static var largest: Self { Self(discardingHigh: 0x00FF_FFFF) }
}
