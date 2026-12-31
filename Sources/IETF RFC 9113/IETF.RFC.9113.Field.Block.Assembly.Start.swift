internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Field.Block.Assembly {

    enum Start: Hashable, Sendable {

        case frame(IETF.RFC.`9113`.Frame, fragment: [Byte])

        case part(IETF.RFC.`9113`.Frame.Part<Swift.Range<Int>>, offset: Int)
    }
}
