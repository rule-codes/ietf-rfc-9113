public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public enum Settings: Hashable, Sendable {

        case values([IETF.RFC.`9113`.Setting])

        case acknowledgement
    }
}
