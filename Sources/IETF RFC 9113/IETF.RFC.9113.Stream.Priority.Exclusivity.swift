public import IETF_RFC

extension IETF.RFC.`9113`.Stream.Priority {

    @frozen public enum Exclusivity: Hashable, Sendable {

        case shared

        case exclusive
    }
}
