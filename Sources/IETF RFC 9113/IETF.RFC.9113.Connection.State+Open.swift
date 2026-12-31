internal import IETF_RFC

extension IETF.RFC.`9113`.Connection.State {

    func entry(_ state: IETF.RFC.`9113`.Stream.State) -> IETF.RFC.`9113`.Connection.Entry {
        IETF.RFC.`9113`.Connection.Entry(
            state: state,
            sending: IETF.RFC.`9113`.Window(available: Int64(remote.initialWindowSize)),
            receiving: IETF.RFC.`9113`.Window(available: Int64(local.initialWindowSize))
        )
    }

    mutating func advanceLocal(to id: IETF.RFC.`9113`.Stream.ID) {
        closures.skip(from: lastLocal, to: id)
        lastLocal = id
    }

    mutating func advanceRemote(to id: IETF.RFC.`9113`.Stream.ID) {
        closures.skip(from: lastRemote, to: id)
        lastRemote = id
    }

    mutating func move(
        _ id: IETF.RFC.`9113`.Stream.ID,
        _ entry: IETF.RFC.`9113`.Connection.Entry,
        to state: IETF.RFC.`9113`.Stream.State
    ) -> IETF.RFC.`9113`.Connection.Change {
        let old = entry.state
        var entry = entry
        entry.state = state
        streams[id] = entry
        return
            switch (old.isActive, state)
        {
        case (false, .closed): .passed(id)
        case (true, .closed): .closed(id)
        case (false, _): .opened(id)
        case (true, _): .none
        }
    }

    mutating func close(_ id: IETF.RFC.`9113`.Stream.ID, _ closure: IETF.RFC.`9113`.Stream.Closure) {
        streams[id] = nil
        closures.insert(id, closure)
    }

    func isPastGoaway(_ id: IETF.RFC.`9113`.Stream.ID) -> Bool {
        id > (streams.isLocal(id) ? goawayReceived : goawaySent) ?? .largest
    }
}
