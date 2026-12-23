public import IETF_RFC

extension IETF.RFC.`9113`.Field {

    @frozen public enum Pseudo: Hashable, Sendable, CaseIterable {

        case method

        case scheme

        case authority

        case path

        case `protocol`

        case status
    }
}

extension IETF.RFC.`9113`.Field.Pseudo {

    public init?(name: String) {
        switch name {
        case ":method": self = .method
        case ":scheme": self = .scheme
        case ":authority": self = .authority
        case ":path": self = .path
        case ":protocol": self = .protocol
        case ":status": self = .status
        default: return nil
        }
    }

    public var name: String {
        switch self {
        case .method: ":method"
        case .scheme: ":scheme"
        case .authority: ":authority"
        case .path: ":path"
        case .protocol: ":protocol"
        case .status: ":status"
        }
    }
}
