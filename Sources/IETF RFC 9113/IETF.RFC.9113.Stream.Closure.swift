public import IETF_RFC

extension IETF.RFC.`9113`.Stream {

    @frozen public enum Closure: Hashable {

        case ended

        case resetLocal(IETF.RFC.`9113`.Error.Code)

        case resetRemote(IETF.RFC.`9113`.Error.Code)

        case goawayLocal

        case goawayRemote

        case refused

        case skipped
    }
}
