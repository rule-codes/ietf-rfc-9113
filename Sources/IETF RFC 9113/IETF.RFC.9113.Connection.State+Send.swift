public import IETF_RFC

extension IETF.RFC.`9113`.Connection.State {

    public mutating func send(
        _ signal: IETF.RFC.`9113`.Connection.Signal
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        try opening.pass(signal)
        switch signal {
        case .preface, .ping, .other: return .none
        case .headers(let id, let end): return try sendHeaders(id, end)
        case .data(let id, let size, let end): return try sendData(id, size, end)
        case .promise(let id, let parent): return try sendPromise(id, on: parent)
        case .reset(let id, let code): return try sendReset(id, code)
        case .settings(let settings): return try send(settings)
        case .acknowledgement: return try sendAcknowledgement()
        case .goaway(let last): return try sendGoaway(last)
        case .window(let id, let increment): return try sendWindow(id, increment)
        }
    }

    private func missing(_ id: IETF.RFC.`9113`.Stream.ID) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard self[id] == .closed else { throw .stream(id, .protocol, .state(.idle)) }
        switch closure(of: id) {
        case .resetRemote, .goawayRemote:
            return .dropped

        case .skipped:
            throw .stream(id, .protocol, .identifier)

        case .ended, .resetLocal, .goawayLocal, .refused, nil:
            throw .stream(id, .streamClosed, .state(.closed))
        }
    }

    private mutating func sendHeaders(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ end: IETF.RFC.`9113`.Stream.End
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        let isFull = remote.maximumConcurrentStreams.map { streams.local >= Int($0) } ?? false
        if let entry = streams[id] {
            guard let state = entry.state.sending(.headers(end)) else {
                throw .stream(id, .protocol, .state(entry.state))
            }
            guard entry.state.isActive || !isFull else { throw .stream(id, .refusedStream, .concurrency) }
            return move(id, entry, to: state)
        }
        guard self[id] == .idle, streams.isLocal(id) else { return try missing(id) }
        guard role == .client else { throw .stream(id, .protocol, .role) }
        guard goawayReceived == nil else { throw .stream(id, .refusedStream, .goaway) }
        guard !isFull else { throw .stream(id, .refusedStream, .concurrency) }
        guard let state = IETF.RFC.`9113`.Stream.State.idle.sending(.headers(end)) else { return try missing(id) }
        advanceLocal(to: id)
        return move(id, entry(.idle), to: state)
    }

    private mutating func sendData(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ size: Int,
        _ end: IETF.RFC.`9113`.Stream.End
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard var entry = streams[id] else { return try missing(id) }
        guard let state = entry.state.sending(.data(end)) else { throw .stream(id, .protocol, .state(entry.state)) }
        guard let connection = sending.taking(size) else { throw .connection(.flowControl, .window) }
        guard let window = entry.sending.taking(size) else { throw .stream(id, .flowControl, .window) }
        sending = connection
        entry.sending = window
        entry.state = state
        streams[id] = entry
        return .data(id, state, window: window, connection: connection)
    }

    private mutating func sendPromise(
        _ id: IETF.RFC.`9113`.Stream.ID,
        on parent: IETF.RFC.`9113`.Stream.ID
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard role == .server else { throw .stream(parent, .protocol, .role) }
        guard remote.push == .enabled else { throw .stream(parent, .protocol, .push) }
        let state = self[parent]
        guard state != .closed else { return try missing(parent) }
        guard !streams.isLocal(parent), state == .open || state == .halfClosedRemote else {
            throw .stream(parent, .protocol, .state(state))
        }
        guard id.isServerInitiated, self[id] == .idle else { throw .stream(id, .protocol, .promised) }
        guard goawayReceived == nil else { throw .stream(id, .refusedStream, .goaway) }
        advanceLocal(to: id)
        streams[id] = entry(.reservedLocal)
        return .reserved(id)
    }

    private mutating func sendReset(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ code: IETF.RFC.`9113`.Error.Code
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard streams[id] != nil else {
            guard self[id] == .closed, closures[id] == .refused else { return try missing(id) }
            close(id, .resetLocal(code))
            return .none
        }
        close(id, .resetLocal(code))
        return .closed(id)
    }

    private mutating func sendGoaway(
        _ last: IETF.RFC.`9113`.Stream.ID
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard last <= goawaySent ?? .largest else { throw .connection(.protocol, .goaway) }
        goawaySent = last
        let closed = streams.remote(after: last)
        for id in closed { close(id, .goawayLocal) }
        return .goaway(closed: closed)
    }

    private mutating func sendWindow(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ increment: IETF.RFC.`9113`.Frame.Window.Increment
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard id != .connection else {
            guard let window = receiving.adding(increment.size) else { throw .connection(.flowControl, .window) }
            receiving = window
            return .window(id, window)
        }
        guard var entry = streams[id] else { return try missing(id) }
        guard entry.state.sending(.window) != nil else { throw .stream(id, .protocol, .state(entry.state)) }
        guard let window = entry.receiving.adding(increment.size) else { throw .stream(id, .flowControl, .window) }
        entry.receiving = window
        streams[id] = entry
        return .window(id, window)
    }
}
