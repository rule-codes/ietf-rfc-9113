public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    @frozen public enum Signal: Hashable {

        case preface

        case headers(IETF.RFC.`9113`.Stream.ID, end: IETF.RFC.`9113`.Stream.End)

        case data(IETF.RFC.`9113`.Stream.ID, size: Int, end: IETF.RFC.`9113`.Stream.End)

        case promise(IETF.RFC.`9113`.Stream.ID, on: IETF.RFC.`9113`.Stream.ID)

        case reset(IETF.RFC.`9113`.Stream.ID, IETF.RFC.`9113`.Error.Code)

        case settings([IETF.RFC.`9113`.Setting])

        case acknowledgement

        case ping

        case goaway(last: IETF.RFC.`9113`.Stream.ID)

        case window(IETF.RFC.`9113`.Stream.ID, IETF.RFC.`9113`.Frame.Window.Increment)

        case other
    }
}
