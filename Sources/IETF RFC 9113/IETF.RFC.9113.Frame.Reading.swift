public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public enum Reading: Hashable, Sendable {

        case frame(IETF.RFC.`9113`.Frame, Header)

        case refused(IETF.RFC.`9113`.Frame.Error, Header)
    }
}

extension IETF.RFC.`9113`.Frame.Reading {

    public var count: Int {
        switch self {
        case .frame(_, let header), .refused(_, let header):
            IETF.RFC.`9113`.Frame.Header.count + header.length.count
        }
    }
}
