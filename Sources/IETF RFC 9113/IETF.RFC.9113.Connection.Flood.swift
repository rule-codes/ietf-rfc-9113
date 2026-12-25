public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    @frozen public enum Flood: Hashable, Sendable {

        case resets

        case settings

        case pings

        case empties
    }
}
