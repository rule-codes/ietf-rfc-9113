public import IETF_RFC

extension IETF.RFC.`9113`.Stream.Priority {

    @frozen public struct Weight: RawRepresentable, Hashable, Sendable {

        public let rawValue: UInt8

        public init(rawValue: UInt8) {
            self.rawValue = rawValue
        }
    }
}
