public import IETF_RFC

extension IETF.RFC.`9113` {

    @frozen public struct Settings: Hashable, Sendable {

        public var headerTableSize: UInt32

        public var push: Push

        public var maximumConcurrentStreams: UInt32?

        public var initialWindowSize: UInt32

        public var maximumFrameSize: Frame.Size

        public var maximumHeaderListSize: UInt32?

        public init() {
            self.headerTableSize = 4_096
            self.push = .enabled
            self.maximumConcurrentStreams = nil
            self.initialWindowSize = 65_535
            self.maximumFrameSize = .initial
            self.maximumHeaderListSize = nil
        }
    }
}

extension IETF.RFC.`9113`.Settings {

    public mutating func apply(_ settings: [IETF.RFC.`9113`.Setting]) throws(IETF.RFC.`9113`.Frame.Error) {
        var applied = self
        for setting in settings {
            try setting.validate()
            switch setting.identifier {
            case .headerTableSize: applied.headerTableSize = setting.value
            case .enablePush: applied.push = setting.value == 0 ? .disabled : .enabled
            case .maximumConcurrentStreams: applied.maximumConcurrentStreams = setting.value
            case .initialWindowSize: applied.initialWindowSize = setting.value
            case .maximumFrameSize: applied.maximumFrameSize = IETF.RFC.`9113`.Frame.Size(discardingHigh: setting.value)
            case .maximumHeaderListSize: applied.maximumHeaderListSize = setting.value
            default: break
            }
        }
        self = applied
    }
}
