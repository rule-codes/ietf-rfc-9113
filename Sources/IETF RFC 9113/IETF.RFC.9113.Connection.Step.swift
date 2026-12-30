public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    @frozen public struct Step: Hashable {

        public let count: Int

        public let event: Event?
    }
}
