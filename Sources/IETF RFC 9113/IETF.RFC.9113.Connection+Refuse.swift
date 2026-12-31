internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    mutating func refuse(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ error: IETF.RFC.`9113`.Frame.Error
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        try tally.add(.resets, within: limits)
        try emit(.reset(.init(stream: id, code: error.code)))
        state.close(id, .resetLocal(error.code))
        return .refused(error)
    }

    mutating func refused(
        _ error: IETF.RFC.`9113`.Frame.Error,
        _ header: IETF.RFC.`9113`.Frame.Header
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let id = header.stream
        if header.kind == .data {
            try state.charge(header.length.count)
            try discard(header.length.count)
        }
        switch state[id] {
        case .idle:
            throw .connection(error.code, error.cause)

        case .closed:
            _ = try state.stray(id)
            return nil

        default:
            throw .stream(id, error.code, error.cause)
        }
    }
}
