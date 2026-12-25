public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Goaway: Hashable, Sendable {

        public let last: IETF.RFC.`9113`.Stream.ID

        public let code: IETF.RFC.`9113`.Error.Code

        public let debug: [Byte]

        public init(
            last: IETF.RFC.`9113`.Stream.ID,
            code: IETF.RFC.`9113`.Error.Code,
            debug: [Byte] = []
        ) {
            self.last = last
            self.code = code
            self.debug = debug
        }
    }
}
