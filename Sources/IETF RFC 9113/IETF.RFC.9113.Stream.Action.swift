public import IETF_RFC

extension IETF.RFC.`9113`.Stream {

    @frozen public enum Action: Hashable {

        case headers(End)

        case data(End)

        case promise

        case reset

        case window
    }
}
