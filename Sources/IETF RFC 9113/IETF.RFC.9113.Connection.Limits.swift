public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    public struct Limits: Hashable, Sendable {

        public var period: Duration

        public var resets: UInt32

        public var settings: UInt32

        public var pings: UInt32

        public var empties: UInt32

        public var streams: UInt32

        public var block: IETF.RFC.`9113`.Frame.Size

        public var continuations: UInt16

        public var fields: UInt32

        public var table: UInt32

        public var remembered: UInt16

        public init() {
            self.period = .seconds(30)
            self.resets = 200
            self.settings = 100
            self.pings = 1_000
            self.empties = 1_000
            self.streams = 100
            self.block = .initial
            self.continuations = 32
            self.fields = 65_536
            self.table = 4_096
            self.remembered = 256
        }
    }
}

extension IETF.RFC.`9113`.Connection.Limits {

    func maximum(of flood: IETF.RFC.`9113`.Connection.Flood) -> UInt32 {
        switch flood {
        case .resets: resets
        case .settings: settings
        case .pings: pings
        case .empties: empties
        }
    }
}
