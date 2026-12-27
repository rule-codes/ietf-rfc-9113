internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    mutating func charge(_ size: Int) throws(IETF.RFC.`9113`.Frame.Error) {
        guard let window = receiving.taking(size) else { throw .connection(.flowControl, .window) }
        receiving = window
    }

    mutating func discard(_ size: Int) throws(IETF.RFC.`9113`.Frame.Error) {
        let (owed, isOver) = withheld.addingReportingOverflow(size)
        guard isOver || owed >= 32_768 else {
            withheld = owed
            return
        }
        withheld = 0
        guard
            let increment = UInt32(exactly: owed).flatMap(IETF.RFC.`9113`.Frame.Window.Increment.init(rawValue:)),
            let window = receiving.adding(increment.size)
        else { return }
        try emit(.window(.init(stream: .connection, increment: increment)))
        receiving = window
    }

    mutating func receive(_ data: IETF.RFC.`9113`.Frame.Data) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let id = data.stream
        if data.bytes.isEmpty && data.end == .open {
            try tally.add(.empties, within: limits)
        }
        try charge(data.size)
        guard var entry = streams[id] else {
            guard state(of: id) == .closed else { throw .connection(.protocol, .state(.idle)) }
            try discard(data.size)
            return try stray(id)
        }
        guard let state = entry.state.receiving(.data(data.end)) else {
            try discard(data.size)
            return try reject(id, in: entry.state)
        }
        guard let window = entry.receiving.taking(data.size) else {
            try discard(data.size)
            return try refuse(id, .flowControl, .window)
        }
        entry.state = state
        entry.receiving = window
        streams[id] = entry
        return .data(data)
    }

    mutating func receive(_ window: IETF.RFC.`9113`.Frame.Window) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let id = window.stream
        guard id != .connection else {
            guard let sum = sending.adding(window.increment.size) else {
                throw .connection(.flowControl, .window)
            }
            sending = sum
            return .window(id)
        }
        guard var entry = streams[id] else {
            guard state(of: id) == .closed else { throw .connection(.protocol, .state(.idle)) }
            return nil
        }
        guard entry.state.receiving(.window) != nil else { throw .connection(.protocol, .state(entry.state)) }
        guard let sum = entry.sending.adding(window.increment.size) else {
            return try refuse(id, .flowControl, .window)
        }
        entry.sending = sum
        streams[id] = entry
        return .window(id)
    }
}
