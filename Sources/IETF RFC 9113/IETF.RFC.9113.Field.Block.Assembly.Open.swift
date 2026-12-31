internal import IETF_RFC

extension IETF.RFC.`9113`.Field.Block.Assembly {

    struct Open: Hashable, Sendable {

        var start: Start

        var count: Int

        var continuations: UInt16
    }
}
