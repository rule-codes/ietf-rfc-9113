public import IETF_RFC

extension IETF.RFC.`9113`.Settings {

    @frozen public enum Push: Hashable, Sendable {

        case enabled

        case disabled
    }
}
