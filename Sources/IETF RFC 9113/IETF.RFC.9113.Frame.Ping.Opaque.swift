public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Ping {

    @frozen public struct Opaque: RawRepresentable, Hashable, Sendable {

        public let rawValue: UInt64

        public init(rawValue: UInt64) {
            self.rawValue = rawValue
        }
    }
}
