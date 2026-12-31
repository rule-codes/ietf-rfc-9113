public import IETF_RFC_9110

extension IETF.RFC.`9113`.Message {

    @frozen public enum Error: Swift::Error, Hashable {

        case status

        case informational(IETF.RFC.`9110`.Status)

        case early

        case late

        case content

        case length

        case trailers
    }
}

extension IETF.RFC.`9113`.Frame.Error {

    public init(_ error: IETF.RFC.`9113`.Message.Error, on id: IETF.RFC.`9113`.Stream.ID) {
        self = .stream(id, .protocol, .message(error))
    }
}
