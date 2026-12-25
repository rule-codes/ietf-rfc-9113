public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Padding: RawRepresentable, Hashable, Sendable {

        public let rawValue: UInt8

        public init(rawValue: UInt8) {
            self.rawValue = rawValue
        }
    }
}
