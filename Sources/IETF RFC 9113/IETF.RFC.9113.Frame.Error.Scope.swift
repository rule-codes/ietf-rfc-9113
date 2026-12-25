public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Error {

    @frozen public enum Scope: Hashable, Sendable {

        case connection

        case stream(IETF.RFC.`9113`.Stream.ID)
    }
}
