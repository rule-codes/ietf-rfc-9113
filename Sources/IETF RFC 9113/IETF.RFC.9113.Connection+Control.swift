public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    public mutating func reset(_ id: IETF.RFC.`9113`.Stream.ID, _ code: IETF.RFC.`9113`.Error.Code) throws(Error) {
        try check()
        guard streams[id] != nil else { throw .state(state(of: id)) }
        try send(.reset(.init(stream: id, code: code)))
        forget(id)
    }

    public mutating func credit(
        _ increment: IETF.RFC.`9113`.Frame.Window.Increment,
        on id: IETF.RFC.`9113`.Stream.ID
    ) throws(Error) {
        try check()
        guard let old = receivingWindow(of: id) else {
            guard state(of: id) == .closed else { throw .state(.idle) }
            return
        }
        if let state = streams[id]?.state {
            guard state != .halfClosedRemote else { return }
            guard state.sending(.window) != nil else { throw .state(state) }
        }
        guard let window = old.adding(increment.size) else { throw .window }
        try send(.window(.init(stream: id, increment: increment)))
        if var entry = streams[id] {
            entry.receiving = window
            streams[id] = entry
        } else {
            receiving = window
        }
    }

    public mutating func ping(_ opaque: IETF.RFC.`9113`.Frame.Ping.Opaque) throws(Error) {
        try check()
        try send(.ping(.init(opaque: opaque)))
    }

    public mutating func goaway(
        _ code: IETF.RFC.`9113`.Error.Code = .none,
        last: IETF.RFC.`9113`.Stream.ID? = nil,
        debug: [Byte] = []
    ) throws(Error) {
        try check()
        let last = min(last ?? lastRemote, goawaySent ?? .largest)
        try send(.goaway(.init(last: last, code: code, debug: debug)))
        goawaySent = last
        streams.removeRemote(after: last)
    }
}
