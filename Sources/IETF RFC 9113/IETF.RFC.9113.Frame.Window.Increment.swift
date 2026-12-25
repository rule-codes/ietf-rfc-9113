public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Window {

    @frozen public struct Increment: RawRepresentable, Hashable, Sendable {

        public let rawValue: UInt32

        public init?(rawValue: UInt32) {
            guard (1...0x7FFF_FFFF).contains(rawValue) else { return nil }
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`9113`.Frame.Window.Increment {

    var size: Int64 {
        Int64(self.rawValue)
    }
}
