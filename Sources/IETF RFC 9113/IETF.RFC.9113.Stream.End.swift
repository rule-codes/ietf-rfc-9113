public import IETF_RFC

extension IETF.RFC.`9113`.Stream {

    @frozen public enum End: Hashable, Sendable {

        case open

        case ended
    }
}
