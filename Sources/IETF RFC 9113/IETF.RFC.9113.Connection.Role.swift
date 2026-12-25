public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    @frozen public enum Role: Hashable, Sendable {

        case client

        case server
    }
}
