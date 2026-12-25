public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Field {

    @frozen public struct Block: Hashable, Sendable {

        public let start: IETF.RFC.`9113`.Frame

        public let fragment: [Byte]
    }
}
