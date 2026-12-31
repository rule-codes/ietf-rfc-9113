internal import IETF_RFC

extension IETF.RFC.`9113`.Connection.Closures {

    struct Record {

        let first: IETF.RFC.`9113`.Stream.ID

        let last: IETF.RFC.`9113`.Stream.ID

        let closure: IETF.RFC.`9113`.Stream.Closure
    }
}
