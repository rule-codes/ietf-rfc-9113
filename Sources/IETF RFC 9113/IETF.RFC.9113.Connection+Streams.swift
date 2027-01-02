internal import Byte
internal import IETF_RFC
internal import IETF_RFC_7541

extension IETF.RFC.`9113`.Connection {

    mutating func decode(_ block: [Byte]) throws(IETF.RFC.`9113`.Frame.Error) -> [IETF.RFC.`7541`.Field]? {
        do throws(IETF.RFC.`7541`.Error) {
            return try decoder.decode(block)
        } catch {
            guard error.keepsTable else { throw .connection(.compression, .compression(error)) }
            return nil
        }
    }

    mutating func receive(
        _ headers: IETF.RFC.`9113`.Frame.Headers,
        _ fields: [IETF.RFC.`7541`.Field]?
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let id = headers.stream
        if case .dropped = try state.receive(.headers(id, end: headers.end)) { return nil }
        guard let fields else { throw .stream(id, .enhanceYourCalm, .compression(.listSize)) }
        return .headers(Headers(stream: id, fields: fields, end: headers.end, priority: headers.priority))
    }

    mutating func receive(
        _ promise: IETF.RFC.`9113`.Frame.Promise,
        _ fields: [IETF.RFC.`7541`.Field]?
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        let id = promise.promised
        if case .dropped = try state.receive(.promise(id, on: promise.stream)) { return nil }
        guard state[promise.stream] != .closed, state.announced.push == .enabled else { throw .stream(id, .cancel, .push) }
        if let maximum = state.announced.maximumConcurrentStreams, state.streams.reserved > Int(maximum) {
            throw .stream(id, .refusedStream, .concurrency)
        }
        guard let fields else { throw .stream(id, .enhanceYourCalm, .compression(.listSize)) }
        return .promise(Promise(stream: promise.stream, promised: id, fields: fields))
    }

    mutating func receive(_ reset: IETF.RFC.`9113`.Frame.Reset) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        try tally.add(.resets, within: limits)
        guard case .closed = try state.receive(.reset(reset.stream, reset.code)) else { return nil }
        return .reset(reset)
    }
}
