public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    @frozen public enum Event: Hashable, Sendable {

        case headers(Headers)

        case data(IETF.RFC.`9113`.Frame.Data)

        case promise(Promise)

        case reset(IETF.RFC.`9113`.Frame.Reset)

        case refused(IETF.RFC.`9113`.Frame.Error)

        case settings([IETF.RFC.`9113`.Setting])

        case acknowledged

        case pong(IETF.RFC.`9113`.Frame.Ping.Opaque)

        case goaway(IETF.RFC.`9113`.Frame.Goaway, unprocessed: [IETF.RFC.`9113`.Stream.ID])

        case window(IETF.RFC.`9113`.Stream.ID)

        case priority(IETF.RFC.`9113`.Frame.Priority)

        case unknown(IETF.RFC.`9113`.Frame.Unknown)
    }
}
