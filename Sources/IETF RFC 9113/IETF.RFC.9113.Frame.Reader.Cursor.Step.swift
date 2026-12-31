public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Reader.Cursor {

    @frozen public struct Step: Hashable {

        public let count: Int

        public let event: Event?
    }
}
