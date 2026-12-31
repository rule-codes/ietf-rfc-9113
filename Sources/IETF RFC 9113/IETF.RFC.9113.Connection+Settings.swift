internal import Byte
internal import Cardinal
public import IETF_RFC
internal import IETF_RFC_7541
internal import Index

extension IETF.RFC.`9113`.Connection {

    mutating func receive(_ settings: [IETF.RFC.`9113`.Setting]) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        try tally.add(.settings, within: limits)
        let old = remote.initialWindowSize
        for setting in settings {
            if role == .client && setting.identifier == .enablePush && setting.value != 0 {
                throw .connection(.protocol, .setting(setting))
            }
            if setting.identifier == .headerTableSize {
                encoder.resize(to: Index<Byte>.Count(Cardinal(UInt(min(setting.value, limits.table)))))
            }
        }
        try remote.apply(settings)
        try streams.shiftSending(by: Int64(remote.initialWindowSize) - Int64(old))
        try emit(.settings(.acknowledgement))
        return .settings(settings)
    }

    mutating func acknowledge() throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        guard !pending.isEmpty else { throw .connection(.protocol, .acknowledgement) }
        let settings = pending.removeFirst()
        let old = local.initialWindowSize
        for setting in settings {
            switch setting.identifier {
            case .headerTableSize: decoder.resize(limit: Index<Byte>.Count(Cardinal(UInt(setting.value))))
            case .maximumHeaderListSize: decoder.resize(listLimit: Index<Byte>.Count(Cardinal(UInt(setting.value))))
            default: break
            }
        }
        try local.apply(settings)
        try streams.shiftReceiving(by: Int64(local.initialWindowSize) - Int64(old))
        return .acknowledged
    }

    public mutating func update(_ settings: [IETF.RFC.`9113`.Setting]) throws(Error) {
        try check()
        for setting in settings where setting.identifier == .enablePush && setting.value != 0 {
            guard role == .client else { throw .role }
        }
        do throws(IETF.RFC.`9113`.Frame.Error) {
            var next = announced
            try next.apply(settings)
            try emit(.settings(.values(settings)))
            announced = next
        } catch {
            throw .frame(error)
        }
        pending.append(settings)
    }
}
