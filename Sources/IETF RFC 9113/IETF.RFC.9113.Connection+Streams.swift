internal import IETF_RFC
internal import IETF_RFC_7541

extension IETF.RFC.`9113`.Connection {

    mutating func receive(_ block: IETF.RFC.`9113`.Field.Block) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let fields: [IETF.RFC.`7541`.Field]?
        do throws(IETF.RFC.`7541`.Error) {
            fields = try decoder.decode(block.fragment)
        } catch {
            guard error.keepsTable else { throw .connection(.compression, .compression(error)) }
            fields = nil
        }
        return switch block.start {
        case .headers(let headers): try receive(headers, fields)
        case .promise(let promise): try receive(promise, fields)
        default: nil
        }
    }

    private mutating func receive(
        _ headers: IETF.RFC.`9113`.Frame.Headers,
        _ fields: [IETF.RFC.`7541`.Field]?
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let id = headers.stream
        let old = state(of: id)
        guard old != .closed else { return try stray(id) }
        if old == .idle {
            guard role == .server && !streams.isLocal(id) else { throw .connection(.protocol, .state(old)) }
            lastRemote = id
            guard !isPastGoaway(id) else { return nil }
        }
        guard let new = old.receiving(.headers(headers.end)) else { return try reject(id, in: old) }
        if !old.isActive && streams.remote >= announced.maximumConcurrentStreams ?? limits.streams {
            return try refuse(id, .refusedStream, .concurrency)
        }
        guard let fields else { return try refuse(id, .enhanceYourCalm, .compression(.listSize)) }
        var entry = streams[id] ?? entry(new)
        entry.state = new
        streams[id] = entry
        return .headers(Headers(stream: id, fields: fields, end: headers.end, priority: headers.priority))
    }

    private mutating func receive(
        _ promise: IETF.RFC.`9113`.Frame.Promise,
        _ fields: [IETF.RFC.`7541`.Field]?
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let id = promise.promised
        guard role == .client else { throw .connection(.protocol, .role) }
        guard local.push == .enabled else { throw .connection(.protocol, .push) }
        guard state(of: id) == .idle else { throw .connection(.protocol, .promised) }
        let parent = state(of: promise.stream)
        switch parent {
        case .open, .halfClosedLocal: break
        case .closed: _ = try stray(promise.stream)
        default: throw .connection(.protocol, .state(parent))
        }
        lastRemote = id
        guard !isPastGoaway(id) else { return nil }
        guard parent != .closed, announced.push == .enabled else { return try refuse(id, .cancel, .push) }
        guard streams.reserved < announced.maximumConcurrentStreams ?? limits.streams else {
            return try refuse(id, .refusedStream, .concurrency)
        }
        guard let fields else { return try refuse(id, .enhanceYourCalm, .compression(.listSize)) }
        streams[id] = entry(.reservedRemote)
        return .promise(Promise(stream: promise.stream, promised: id, fields: fields))
    }

    mutating func receive(_ reset: IETF.RFC.`9113`.Frame.Reset) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        try tally.add(.resets, within: limits)
        let id = reset.stream
        guard state(of: id) != .idle else { throw .connection(.protocol, .state(.idle)) }
        guard streams[id] != nil else { return nil }
        streams[id] = nil
        return .reset(reset)
    }
}
