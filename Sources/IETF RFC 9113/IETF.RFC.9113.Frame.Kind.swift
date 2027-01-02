public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Kind: RawRepresentable, Hashable {

        public let rawValue: UInt8

        public init(rawValue: UInt8) {
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`9113`.Frame.Kind: CaseIterable {

    @inlinable
    public static var data: Self { Self(rawValue: 0x00) }

    @inlinable
    public static var headers: Self { Self(rawValue: 0x01) }

    @inlinable
    public static var priority: Self { Self(rawValue: 0x02) }

    @inlinable
    public static var reset: Self { Self(rawValue: 0x03) }

    @inlinable
    public static var settings: Self { Self(rawValue: 0x04) }

    @inlinable
    public static var promise: Self { Self(rawValue: 0x05) }

    @inlinable
    public static var ping: Self { Self(rawValue: 0x06) }

    @inlinable
    public static var goaway: Self { Self(rawValue: 0x07) }

    @inlinable
    public static var window: Self { Self(rawValue: 0x08) }

    @inlinable
    public static var continuation: Self { Self(rawValue: 0x09) }

    public static var allCases: [Self] {
        [.data, .headers, .priority, .reset, .settings, .promise, .ping, .goaway, .window, .continuation]
    }
}

extension IETF.RFC.`9113`.Frame.Kind {

    @inlinable
    public var name: String? {
        switch self {
        case .data: "DATA"
        case .headers: "HEADERS"
        case .priority: "PRIORITY"
        case .reset: "RST_STREAM"
        case .settings: "SETTINGS"
        case .promise: "PUSH_PROMISE"
        case .ping: "PING"
        case .goaway: "GOAWAY"
        case .window: "WINDOW_UPDATE"
        case .continuation: "CONTINUATION"
        default: nil
        }
    }

    var isConnectionWide: Bool {
        switch self {
        case .headers, .reset, .settings, .promise, .ping, .goaway, .window, .continuation: true
        default: false
        }
    }
}
