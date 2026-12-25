public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    @frozen public enum Error: Swift::Error, Hashable {

        case ended(IETF.RFC.`9113`.Frame.Error)

        case closing

        case role

        case state(IETF.RFC.`9113`.Stream.State)

        case concurrency

        case exhausted

        case push

        case window

        case frame(IETF.RFC.`9113`.Frame.Error)
    }
}
