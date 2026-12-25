public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    public mutating func reset(_ id: IETF.RFC.`9113`.Stream.ID, _ code: IETF.RFC.`9113`.Error.Code) throws(Error) {
        try check()
        guard let entry = streams[id] else { throw .state(state(of: id)) }
        guard entry.state.sending(.reset) != nil else { throw .state(entry.state) }
        do throws(IETF.RFC.`9113`.Frame.Error) {
            try close(id, code)
        } catch {
            throw .frame(error)
        }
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
        do throws(IETF.RFC.`9113`.Frame.Error) {
            try emit(.window(.init(stream: id, increment: increment)))
        } catch {
            throw .frame(error)
        }
        if var entry = streams[id] {
            entry.receiving = window
            streams[id] = entry
        } else {
            receiving = window
        }
    }

    public mutating func ping(_ opaque: IETF.RFC.`9113`.Frame.Ping.Opaque) throws(Error) {
        try check()
        do throws(IETF.RFC.`9113`.Frame.Error) {
            try emit(.ping(.init(opaque: opaque)))
        } catch {
            throw .frame(error)
        }
    }

    public mutating func goaway(
        _ code: IETF.RFC.`9113`.Error.Code = .none,
        last: IETF.RFC.`9113`.Stream.ID? = nil,
        debug: [Byte] = []
    ) throws(Error) {
        try check()
        let last = min(last ?? lastRemote, goawaySent ?? .largest)
        do throws(IETF.RFC.`9113`.Frame.Error) {
            try emit(.goaway(.init(last: last, code: code, debug: debug)))
        } catch {
            throw .frame(error)
        }
        goawaySent = last
        streams.removeRemote(after: last)
    }
}
