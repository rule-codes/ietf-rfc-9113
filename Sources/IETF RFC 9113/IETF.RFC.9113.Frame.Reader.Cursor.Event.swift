public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Reader.Cursor {

    @frozen public enum Event: Hashable {

        case preface

        case data(
            IETF.RFC.`9113`.Frame.Part<Swift.Range<Int>>,
            IETF.RFC.`9113`.Frame.Header,
            flowControlled: Int,
            remaining: Int
        )

        case part(IETF.RFC.`9113`.Frame.Part<Swift.Range<Int>>, IETF.RFC.`9113`.Frame.Header)

        case settings(Swift.Range<Int>, IETF.RFC.`9113`.Frame.Header)

        case frame(IETF.RFC.`9113`.Frame, IETF.RFC.`9113`.Frame.Header)

        case refused(IETF.RFC.`9113`.Frame.Error, IETF.RFC.`9113`.Frame.Header)
    }
}
