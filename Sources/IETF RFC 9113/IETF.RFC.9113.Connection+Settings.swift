internal import Byte
internal import Cardinal
public import IETF_RFC
internal import IETF_RFC_7541
internal import Index

extension IETF.RFC.`9113`.Connection {

    mutating func receive(_ settings: [IETF.RFC.`9113`.Setting]) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        try tally.add(.settings, within: limits)
        _ = try state.receive(.settings(settings))
        for setting in settings where setting.identifier == .headerTableSize {
            encoder.resize(to: Index<Byte>.Count(Cardinal(UInt(min(setting.value, limits.table)))))
        }
        _ = try state.send(.acknowledgement)
        try emit(.settings(.acknowledgement))
        return .settings(settings)
    }

    mutating func acknowledge() throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        guard case .settings(let settings, from: _, to: _) = try state.receive(.acknowledgement) else { return nil }
        for setting in settings {
            switch setting.identifier {
            case .headerTableSize: decoder.resize(limit: Index<Byte>.Count(Cardinal(UInt(setting.value))))
            case .maximumHeaderListSize: decoder.resize(listLimit: Index<Byte>.Count(Cardinal(UInt(setting.value))))
            default: break
            }
        }
        return .acknowledged
    }

    public mutating func update(_ settings: [IETF.RFC.`9113`.Setting]) throws(Error) {
        try check()
        let old = state
        _ = try told(.settings(settings))
        do throws(IETF.RFC.`9113`.Frame.Error) {
            try emit(.settings(.values(settings)))
        } catch {
            state = old
            throw .frame(error)
        }
    }
}
