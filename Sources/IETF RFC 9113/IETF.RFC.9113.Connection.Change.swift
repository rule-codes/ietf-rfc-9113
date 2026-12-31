public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    @frozen public enum Change: Hashable {

        case none

        case dropped

        case reserved(IETF.RFC.`9113`.Stream.ID)

        case opened(IETF.RFC.`9113`.Stream.ID)

        case closed(IETF.RFC.`9113`.Stream.ID)

        case passed(IETF.RFC.`9113`.Stream.ID)

        case data(IETF.RFC.`9113`.Stream.ID, IETF.RFC.`9113`.Stream.State, window: IETF.RFC.`9113`.Window, connection: IETF.RFC.`9113`.Window)

        case window(IETF.RFC.`9113`.Stream.ID, IETF.RFC.`9113`.Window)

        case settings([IETF.RFC.`9113`.Setting], from: IETF.RFC.`9113`.Settings, to: IETF.RFC.`9113`.Settings)

        case goaway(closed: [IETF.RFC.`9113`.Stream.ID])
    }
}
