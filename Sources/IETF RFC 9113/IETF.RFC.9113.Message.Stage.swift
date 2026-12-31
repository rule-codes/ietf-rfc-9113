public import IETF_RFC

extension IETF.RFC.`9113`.Message {

    @frozen public enum Stage: Hashable {

        case head

        case content

        case tunnel

        case ended
    }
}
