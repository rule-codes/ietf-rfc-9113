internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    struct Entry {

        var state: IETF.RFC.`9113`.Stream.State

        var sending: IETF.RFC.`9113`.Window

        var receiving: IETF.RFC.`9113`.Window
    }
}
