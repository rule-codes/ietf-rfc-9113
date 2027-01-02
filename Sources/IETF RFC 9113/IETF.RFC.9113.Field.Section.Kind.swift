public import IETF_RFC

extension IETF.RFC.`9113`.Field.Section {

    @frozen public enum Kind: Hashable, CaseIterable {

        case request

        case response

        case trailers
    }
}

extension IETF.RFC.`9113`.Field.Section.Kind {

    public func admits(_ name: IETF.RFC.`9113`.Field.Pseudo) -> Bool {
        switch self {
        case .request: name != .status
        case .response: name == .status
        case .trailers: false
        }
    }
}
