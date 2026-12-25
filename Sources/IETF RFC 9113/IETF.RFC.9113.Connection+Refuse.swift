internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    mutating func refuse(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ code: IETF.RFC.`9113`.Error.Code,
        _ cause: IETF.RFC.`9113`.Frame.Error.Cause
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        try tally.add(.resets, within: limits)
        try close(id, code)
        return .refused(.stream(id, code, cause))
    }

    mutating func close(_ id: IETF.RFC.`9113`.Stream.ID, _ code: IETF.RFC.`9113`.Error.Code) throws(IETF.RFC.`9113`.Frame.Error) {
        try emit(.reset(.init(stream: id, code: code)))
        streams[id] = nil
        resets.insert(id)
    }

    mutating func refused(
        _ error: IETF.RFC.`9113`.Frame.Error,
        _ header: IETF.RFC.`9113`.Frame.Header
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let id = header.stream
        if header.kind == .data {
            try charge(header.length.count)
            try discard(header.length.count)
        }
        return switch state(of: id) {
        case .idle: throw .connection(error.code, error.cause)
        case .closed: try stray(id)
        default: try refuse(id, error.code, error.cause)
        }
    }

    func isPastGoaway(_ id: IETF.RFC.`9113`.Stream.ID) -> Bool {
        !streams.isLocal(id) && id > goawaySent ?? .largest
    }

    mutating func stray(_ id: IETF.RFC.`9113`.Stream.ID) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        guard resets.contains(id) || isPastGoaway(id) else { throw .connection(.streamClosed, .state(.closed)) }
        return nil
    }

    mutating func reject(
        _ id: IETF.RFC.`9113`.Stream.ID,
        in state: IETF.RFC.`9113`.Stream.State
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        guard state == .halfClosedRemote else { throw .connection(.protocol, .state(state)) }
        return try refuse(id, .streamClosed, .state(state))
    }
}
