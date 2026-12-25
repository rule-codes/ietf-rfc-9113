public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Error {

    @frozen public enum Cause: Hashable, Sendable {

        case size

        case identifier

        case padding

        case promised

        case increment

        case setting(IETF.RFC.`9113`.Setting)

        case interrupted

        case continuation

        case block
    }
}
