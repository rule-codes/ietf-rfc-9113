public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    public mutating func reset(_ id: IETF.RFC.`9113`.Stream.ID, _ code: IETF.RFC.`9113`.Error.Code) throws(Error) {
        try check()
        guard state.streams[id] != nil else { throw .state(state[id]) }
        _ = try told(.reset(id, code))
        try send(.reset(.init(stream: id, code: code)))
    }

    public mutating func credit(
        _ increment: IETF.RFC.`9113`.Frame.Window.Increment,
        on id: IETF.RFC.`9113`.Stream.ID
    ) throws(Error) {
        try check()
        if id != .connection {
            switch state[id] {
            case .closed, .halfClosedRemote: return
            default: break
            }
        }
        _ = try told(.window(id, increment))
        try send(.window(.init(stream: id, increment: increment)))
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
        let last = min(last ?? state.lastRemote, state.goawaySent ?? .largest)
        try send(.goaway(.init(last: last, code: code, debug: debug)))
        _ = try told(.goaway(last: last))
    }
}
