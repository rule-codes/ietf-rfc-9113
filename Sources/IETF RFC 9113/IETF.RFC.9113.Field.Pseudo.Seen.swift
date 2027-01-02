import IETF_RFC

extension IETF.RFC.`9113`.Field.Pseudo {

    struct Seen: OptionSet, Hashable {

        let rawValue: UInt8
    }
}

extension IETF.RFC.`9113`.Field.Pseudo.Seen {

    init(_ name: IETF.RFC.`9113`.Field.Pseudo) {
        self =
            switch name {
            case .method: Self(rawValue: 0x01)
            case .scheme: Self(rawValue: 0x02)
            case .authority: Self(rawValue: 0x04)
            case .path: Self(rawValue: 0x08)
            case .protocol: Self(rawValue: 0x10)
            case .status: Self(rawValue: 0x20)
            }
    }
}
