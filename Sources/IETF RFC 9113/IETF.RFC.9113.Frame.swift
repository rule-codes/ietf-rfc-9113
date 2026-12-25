public import IETF_RFC

extension IETF.RFC.`9113` {

    @frozen public enum Frame: Hashable, Sendable {

        case data(Data)

        case headers(Headers)

        case priority(Priority)

        case reset(Reset)

        case settings(Settings)

        case promise(Promise)

        case ping(Ping)

        case goaway(Goaway)

        case window(Window)

        case continuation(Continuation)

        case unknown(Unknown)
    }
}
