public import IETF_RFC

extension IETF.RFC.`9113`.Connection.State {

    public mutating func receive(
        _ signal: IETF.RFC.`9113`.Connection.Signal
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        try arriving.pass(signal)
        switch signal {
        case .preface, .ping, .other: return .none
        case .headers(let id, let end): return try receiveHeaders(id, end)
        case .data(let id, let size, let end): return try receiveData(id, size, end)
        case .promise(let id, let parent): return try receivePromise(id, on: parent)
        case .reset(let id, let code): return try receiveReset(id, code)
        case .settings(let settings): return try receive(settings)
        case .acknowledgement: return try receiveAcknowledgement()
        case .goaway(let last): return try receiveGoaway(last)
        case .window(let id, let increment): return try receiveWindow(id, increment)
        }
    }

    mutating func charge(_ size: Int) throws(IETF.RFC.`9113`.Frame.Error) {
        guard let window = receiving.taking(size) else { throw .connection(.flowControl, .window) }
        receiving = window
    }

    func stray(_ id: IETF.RFC.`9113`.Stream.ID) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard streams.isLocal(id) || !isPastGoaway(id) else { return .dropped }
        switch closure(of: id) {
        case .resetLocal, .goawayLocal, .refused: return .dropped
        case nil where isForgiving: return .dropped
        case .skipped: throw .connection(.protocol, .identifier)
        case .ended, .resetRemote, .goawayRemote, nil: throw .connection(.streamClosed, .state(.closed))
        }
    }

    private func missing(_ id: IETF.RFC.`9113`.Stream.ID) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard id != .connection else { throw .connection(.protocol, .identifier) }
        guard self[id] == .closed else { throw .connection(.protocol, .state(.idle)) }
        return try stray(id)
    }

    private func rejection(_ id: IETF.RFC.`9113`.Stream.ID, _ state: IETF.RFC.`9113`.Stream.State) -> IETF.RFC.`9113`.Frame.Error {
        state == .halfClosedRemote
            ? .stream(id, .streamClosed, .state(state)) : .connection(.protocol, .state(state))
    }

    private mutating func refuse(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ code: IETF.RFC.`9113`.Error.Code,
        _ cause: IETF.RFC.`9113`.Frame.Error.Cause
    ) -> IETF.RFC.`9113`.Frame.Error {
        closures.insert(id, .refused)
        return .stream(id, code, cause)
    }

    private mutating func receiveHeaders(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ end: IETF.RFC.`9113`.Stream.End
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard id != .connection else { throw .connection(.protocol, .identifier) }
        let isFull = announced.maximumConcurrentStreams.map { streams.remote >= Int($0) } ?? false
        if let entry = streams[id] {
            guard let state = entry.state.receiving(.headers(end)) else { throw rejection(id, entry.state) }
            guard entry.state.isActive || !isFull else { throw .stream(id, .refusedStream, .concurrency) }
            return move(id, entry, to: state)
        }
        guard self[id] == .idle else { return try stray(id) }
        guard role == .server, !streams.isLocal(id), let state = IETF.RFC.`9113`.Stream.State.idle.receiving(.headers(end)) else {
            throw .connection(.protocol, .state(.idle))
        }
        advanceRemote(to: id)
        guard !isPastGoaway(id) else { return .dropped }
        guard !isFull else { throw refuse(id, .refusedStream, .concurrency) }
        return move(id, entry(.idle), to: state)
    }

    private mutating func receiveData(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ size: Int,
        _ end: IETF.RFC.`9113`.Stream.End
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        try charge(size)
        guard var entry = streams[id] else { return try missing(id) }
        guard let state = entry.state.receiving(.data(end)) else { throw rejection(id, entry.state) }
        guard let window = entry.receiving.taking(size) else { throw .stream(id, .flowControl, .window) }
        entry.receiving = window
        entry.state = state
        streams[id] = entry
        return .data(id, state, window: window, connection: receiving)
    }

    private mutating func receivePromise(
        _ id: IETF.RFC.`9113`.Stream.ID,
        on parent: IETF.RFC.`9113`.Stream.ID
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard role == .client else { throw .connection(.protocol, .role) }
        guard local.push == .enabled else { throw .connection(.protocol, .push) }
        guard id.isServerInitiated, self[id] == .idle else { throw .connection(.protocol, .promised) }
        let state = self[parent]
        switch state {
        case .open, .halfClosedLocal: break
        case .closed: _ = try stray(parent)
        default: throw .connection(.protocol, .state(state))
        }
        advanceRemote(to: id)
        guard !isPastGoaway(id) else { return .dropped }
        guard state != .closed, announced.push == .enabled else { throw refuse(id, .cancel, .push) }
        streams[id] = entry(.reservedRemote)
        return .reserved(id)
    }

    private mutating func receiveReset(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ code: IETF.RFC.`9113`.Error.Code
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard streams[id] != nil else { return try ignored(id) }
        close(id, .resetRemote(code))
        return .closed(id)
    }

    private func ignored(_ id: IETF.RFC.`9113`.Stream.ID) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard self[id] == .closed else { throw .connection(.protocol, .state(.idle)) }
        guard id != .connection, closure(of: id) != .skipped else { throw .connection(.protocol, .identifier) }
        return .dropped
    }

    private mutating func receiveGoaway(
        _ last: IETF.RFC.`9113`.Stream.ID
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard last <= goawayReceived ?? .largest else { throw .connection(.protocol, .goaway) }
        goawayReceived = last
        let closed = streams.local(after: last)
        for id in closed { close(id, .goawayRemote) }
        return .goaway(closed: closed)
    }

    private mutating func receiveWindow(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ increment: IETF.RFC.`9113`.Frame.Window.Increment
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard id != .connection else {
            guard let window = sending.adding(increment.size) else { throw .connection(.flowControl, .window) }
            sending = window
            return .window(id, window)
        }
        guard var entry = streams[id] else { return try ignored(id) }
        guard entry.state.receiving(.window) != nil else { throw .connection(.protocol, .state(entry.state)) }
        guard let window = entry.sending.adding(increment.size) else { throw .stream(id, .flowControl, .window) }
        entry.sending = window
        streams[id] = entry
        return .window(id, window)
    }
}
