internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Reader.Cursor {

    enum Stage: Hashable {

        case preface(matched: Int)

        case header

        case data(
            IETF.RFC.`9113`.Frame.Header,
            remaining: Int,
            padding: IETF.RFC.`9113`.Frame.Padding?,
            uncounted: Int
        )

        case discarding(Int)
    }
}
