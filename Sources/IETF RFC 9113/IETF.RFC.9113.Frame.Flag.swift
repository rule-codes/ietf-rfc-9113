public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Flag: OptionSet, Hashable, Sendable {

        public let rawValue: UInt8

        public init(rawValue: UInt8) {
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`9113`.Frame.Flag {

    public static var endStream: Self { Self(rawValue: 0x01) }

    public static var acknowledgement: Self { Self(rawValue: 0x01) }

    public static var endHeaders: Self { Self(rawValue: 0x04) }

    public static var padded: Self { Self(rawValue: 0x08) }

    public static var priority: Self { Self(rawValue: 0x20) }
}
