public import Byte
public import IETF_RFC
public import IETF_RFC_7541

extension IETF.RFC.`9113`.Connection {

    func check() throws(Error) {
        if case .ended(let error) = stage { throw .ended(error) }
    }

    private func next() throws(Error) -> IETF.RFC.`9113`.Stream.ID {
        guard goawayReceived == nil else { throw .closing }
        guard lastLocal != .connection else { return role == .client ? .one : .two }
        guard let id = lastLocal.next else { throw .exhausted }
        return id
    }

    public mutating func open(
        _ fields: [IETF.RFC.`7541`.Field],
        end: IETF.RFC.`9113`.Stream.End = .open,
        priority: IETF.RFC.`9113`.Stream.Priority? = nil
    ) throws(Error) -> IETF.RFC.`9113`.Stream.ID {
        try check()
        guard role == .client else { throw .role }
        let id = try next()
        try headers(fields, on: id, from: entry(.idle), end: end, priority: priority)
        lastLocal = id
        return id
    }

    public mutating func send(
        _ fields: [IETF.RFC.`7541`.Field],
        on id: IETF.RFC.`9113`.Stream.ID,
        end: IETF.RFC.`9113`.Stream.End = .open
    ) throws(Error) {
        try check()
        guard let entry = streams[id] else { throw .state(state(of: id)) }
        try headers(fields, on: id, from: entry, end: end, priority: nil)
    }

    private mutating func headers(
        _ fields: [IETF.RFC.`7541`.Field],
        on id: IETF.RFC.`9113`.Stream.ID,
        from entry: Entry,
        end: IETF.RFC.`9113`.Stream.End,
        priority: IETF.RFC.`9113`.Stream.Priority?
    ) throws(Error) {
        guard let state = entry.state.sending(.headers(end)) else { throw .state(entry.state) }
        if let maximum = remote.maximumConcurrentStreams, !entry.state.isActive, streams.local >= maximum {
            throw .concurrency
        }
        let block = encoder.encode(fields)
        let first = block.prefix(remote.maximumFrameSize.count - (priority == nil ? 0 : 5))
        let rest = block.dropFirst(first.count)
        do throws(IETF.RFC.`9113`.Frame.Error) {
            try emit(
                .headers(
                    .init(
                        stream: id,
                        fragment: Array(first),
                        end: end,
                        completion: rest.isEmpty ? .completed : .continued,
                        priority: priority
                    )
                )
            )
            try finish(rest, on: id)
        } catch {
            throw .frame(error)
        }
        var entry = entry
        entry.state = state
        streams[id] = entry
    }

    private mutating func finish(_ block: ArraySlice<Byte>, on id: IETF.RFC.`9113`.Stream.ID) throws(IETF.RFC.`9113`.Frame.Error) {
        var rest = block
        while !rest.isEmpty {
            let part = rest.prefix(remote.maximumFrameSize.count)
            rest = rest.dropFirst(part.count)
            try emit(
                .continuation(
                    .init(stream: id, fragment: Array(part), completion: rest.isEmpty ? .completed : .continued)
                )
            )
        }
    }

    public mutating func promise(
        _ fields: [IETF.RFC.`7541`.Field],
        on parent: IETF.RFC.`9113`.Stream.ID
    ) throws(Error) -> IETF.RFC.`9113`.Stream.ID {
        try check()
        guard role == .server else { throw .role }
        guard remote.push == .enabled else { throw .push }
        let state = state(of: parent)
        guard !streams.isLocal(parent), state == .open || state == .halfClosedRemote else { throw .state(state) }
        let id = try next()
        let block = encoder.encode(fields)
        let first = block.prefix(remote.maximumFrameSize.count - 4)
        let rest = block.dropFirst(first.count)
        do throws(IETF.RFC.`9113`.Frame.Error) {
            try emit(
                .promise(
                    .init(
                        stream: parent,
                        promised: id,
                        fragment: Array(first),
                        completion: rest.isEmpty ? .completed : .continued
                    )
                )
            )
            try finish(rest, on: parent)
        } catch {
            throw .frame(error)
        }
        lastLocal = id
        streams[id] = entry(.reservedLocal)
        return id
    }

    public mutating func send(
        _ bytes: inout ArraySlice<Byte>,
        on id: IETF.RFC.`9113`.Stream.ID,
        end: IETF.RFC.`9113`.Stream.End = .open,
        padding: IETF.RFC.`9113`.Frame.Padding? = nil
    ) throws(Error) {
        try check()
        guard var entry = streams[id] else { throw .state(state(of: id)) }
        guard entry.state.sending(.data(end)) != nil else { throw .state(entry.state) }
        guard !bytes.isEmpty || end == .ended else { return }
        repeat {
            let window = Int(clamping: min(sending.available, entry.sending.available))
            let room = min(window, remote.maximumFrameSize.count) - padding.size
            guard room > 0 || (bytes.isEmpty && (room == 0 || padding == nil)) else { return }
            let part = bytes.prefix(max(room, 0))
            let rest = bytes.dropFirst(part.count)
            let data = IETF.RFC.`9113`.Frame.Data(
                stream: id,
                bytes: Array(part),
                end: rest.isEmpty ? end : .open,
                padding: padding
            )
            guard
                let state = entry.state.sending(.data(data.end)),
                let connection = sending.taking(data.size),
                let stream = entry.sending.taking(data.size)
            else { throw .window }
            do throws(IETF.RFC.`9113`.Frame.Error) {
                try emit(.data(data))
            } catch {
                throw .frame(error)
            }
            bytes = rest
            sending = connection
            entry.sending = stream
            entry.state = state
            streams[id] = entry
        } while !bytes.isEmpty
    }
}
