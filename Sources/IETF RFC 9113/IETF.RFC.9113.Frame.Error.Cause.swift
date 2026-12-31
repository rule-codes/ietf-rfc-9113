public import IETF_RFC
public import IETF_RFC_7541

extension IETF.RFC.`9113`.Frame.Error {

    @frozen public enum Cause: Hashable {

        case size

        case identifier

        case padding

        case promised

        case increment

        case setting(IETF.RFC.`9113`.Setting)

        case interrupted

        case continuation

        case block

        case preface

        case role

        case state(IETF.RFC.`9113`.Stream.State)

        case window

        case concurrency

        case push

        case acknowledgement

        case goaway

        case flood(IETF.RFC.`9113`.Connection.Flood)

        case message(IETF.RFC.`9113`.Message.Error)

        case compression(IETF.RFC.`7541`.Error)
    }
}
