public import Byte
public import IETF_RFC
public import IETF_RFC_7541

extension IETF.RFC.`9113`.Connection {

    func check() throws(Error) {
        if let ended { throw .ended(ended) }
    }

    mutating func send(_ frame: IETF.RFC.`9113`.Frame) throws(Error) {
        do throws(IETF.RFC.`9113`.Frame.Error) {
            try emit(frame)
        } catch {
            throw .frame(error)
        }
    }

    mutating func told(_ signal: Signal) throws(Error) -> Change {
        do throws(IETF.RFC.`9113`.Frame.Error) {
            return try state.send(signal)
        } catch {
            throw Error(error)
        }
    }

    public mutating func open(
        _ fields: [IETF.RFC.`7541`.Field],
        end: IETF.RFC.`9113`.Stream.End = .open,
        priority: IETF.RFC.`9113`.Stream.Priority? = nil
    ) throws(Error) -> IETF.RFC.`9113`.Stream.ID {
        try check()
        guard role == .client else { throw .role }
        guard state.goawayReceived == nil else { throw .closing }
        guard let id = state.next else { throw .exhausted }
        try headers(fields, on: id, end: end, priority: priority)
        return id
    }

    public mutating func send(
        _ fields: [IETF.RFC.`7541`.Field],
        on id: IETF.RFC.`9113`.Stream.ID,
        end: IETF.RFC.`9113`.Stream.End = .open
    ) throws(Error) {
        try check()
        guard state.streams[id] != nil else { throw .state(state[id]) }
        try headers(fields, on: id, end: end, priority: nil)
    }

    private mutating func headers(
        _ fields: [IETF.RFC.`7541`.Field],
        on id: IETF.RFC.`9113`.Stream.ID,
        end: IETF.RFC.`9113`.Stream.End,
        priority: IETF.RFC.`9113`.Stream.Priority?
    ) throws(Error) {
        _ = try told(.headers(id, end: end))
        let block = encoder.encode(fields)
        let first = first(of: block, after: priority == nil ? 0 : 5)
        let rest = block.dropFirst(first.count)
        try send(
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
    }

    private func first(of block: [Byte], after reserved: UInt8) -> ArraySlice<Byte> {
        block.prefix(max(remote.maximumFrameSize.count, 16_384) - Int(reserved))
    }

    private mutating func finish(_ block: ArraySlice<Byte>, on id: IETF.RFC.`9113`.Stream.ID) throws(Error) {
        var rest = block
        while !rest.isEmpty {
            let part = rest.prefix(remote.maximumFrameSize.count)
            rest = rest.dropFirst(part.count)
            try send(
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
        guard let id = state.next else { throw .exhausted }
        if case .dropped = try told(.promise(id, on: parent)) { throw .state(.closed) }
        let block = encoder.encode(fields)
        let first = first(of: block, after: 4)
        let rest = block.dropFirst(first.count)
        try send(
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
        return id
    }

    public mutating func send(
        _ bytes: inout ArraySlice<Byte>,
        on id: IETF.RFC.`9113`.Stream.ID,
        end: IETF.RFC.`9113`.Stream.End = .open,
        padding: IETF.RFC.`9113`.Frame.Padding? = nil
    ) throws(Error) {
        try check()
        guard let entry = state.streams[id] else { throw .state(state[id]) }
        guard entry.state.sending(.data(end)) != nil else { throw .state(entry.state) }
        guard !bytes.isEmpty || end == .ended else { return }
        while let stream = state.sendingWindow(of: id) {
            let window = max(0, Int(clamping: min(state.sending.available, stream.available)))
            let room = min(window, remote.maximumFrameSize.count) - padding.size
            let part = bytes.prefix(max(room, 0))
            let rest = bytes.dropFirst(part.count)
            let end = rest.isEmpty ? end : .open
            let size = part.count + padding.size
            guard !part.isEmpty || bytes.isEmpty, size == 0 || size <= window else { return }
            _ = try told(.data(id, size: size, end: end))
            try send(.data(.init(stream: id, bytes: Array(part), end: end, padding: padding)))
            bytes = rest
            guard !bytes.isEmpty else { return }
        }
    }
}
