internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    mutating func discard(_ size: Int) throws(IETF.RFC.`9113`.Frame.Error) {
        let (owed, isOver) = withheld.addingReportingOverflow(size)
        guard isOver || owed >= 32_768 else {
            withheld = owed
            return
        }
        withheld = 0
        guard
            let increment = UInt32(exactly: owed).flatMap(IETF.RFC.`9113`.Frame.Window.Increment.init(rawValue:)),
            state.receiving.adding(increment.size) != nil
        else { return }
        _ = try state.send(.window(.connection, increment))
        try emit(.window(.init(stream: .connection, increment: increment)))
    }

    mutating func receive(_ data: IETF.RFC.`9113`.Frame.Data) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        if data.bytes.isEmpty && data.end == .open {
            try tally.add(.empties, within: limits)
        }
        do throws(IETF.RFC.`9113`.Frame.Error) {
            guard case .dropped = try state.receive(.data(data.stream, size: data.size, end: data.end)) else {
                return .data(data)
            }
        } catch {
            if case .stream = error.scope { try discard(data.size) }
            throw error
        }
        try discard(data.size)
        return nil
    }
}
