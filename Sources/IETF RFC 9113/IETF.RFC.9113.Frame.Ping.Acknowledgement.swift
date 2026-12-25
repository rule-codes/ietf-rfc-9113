public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Ping {

    @frozen public enum Acknowledgement: Hashable, Sendable {

        case requested

        case acknowledged
    }
}
