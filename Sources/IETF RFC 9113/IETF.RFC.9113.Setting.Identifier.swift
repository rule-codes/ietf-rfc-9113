public import IETF_RFC

extension IETF.RFC.`9113`.Setting {

    @frozen public struct Identifier: RawRepresentable, Hashable {

        public let rawValue: UInt16

        public init(rawValue: UInt16) {
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`9113`.Setting.Identifier: CaseIterable {

    public static var headerTableSize: Self { Self(rawValue: 0x01) }

    public static var enablePush: Self { Self(rawValue: 0x02) }

    public static var maximumConcurrentStreams: Self { Self(rawValue: 0x03) }

    public static var initialWindowSize: Self { Self(rawValue: 0x04) }

    public static var maximumFrameSize: Self { Self(rawValue: 0x05) }

    public static var maximumHeaderListSize: Self { Self(rawValue: 0x06) }

    public static var enableConnectProtocol: Self { Self(rawValue: 0x08) }

    public static var allCases: [Self] {
        [.headerTableSize, .enablePush, .maximumConcurrentStreams, .initialWindowSize, .maximumFrameSize, .maximumHeaderListSize]
    }
}

extension IETF.RFC.`9113`.Setting.Identifier {

    public var name: String? {
        switch self {
        case .headerTableSize: "SETTINGS_HEADER_TABLE_SIZE"
        case .enablePush: "SETTINGS_ENABLE_PUSH"
        case .maximumConcurrentStreams: "SETTINGS_MAX_CONCURRENT_STREAMS"
        case .initialWindowSize: "SETTINGS_INITIAL_WINDOW_SIZE"
        case .maximumFrameSize: "SETTINGS_MAX_FRAME_SIZE"
        case .maximumHeaderListSize: "SETTINGS_MAX_HEADER_LIST_SIZE"
        case .enableConnectProtocol: "SETTINGS_ENABLE_CONNECT_PROTOCOL"
        default: nil
        }
    }
}
