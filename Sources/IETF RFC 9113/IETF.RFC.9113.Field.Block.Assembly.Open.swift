internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Field.Block.Assembly {

    struct Open: Hashable, Sendable {

        let start: IETF.RFC.`9113`.Frame

        var fragment: [Byte]

        var count: UInt16

        init(start: IETF.RFC.`9113`.Frame) {
            self.start = start
            self.fragment = []
            self.count = 0
        }
    }
}
