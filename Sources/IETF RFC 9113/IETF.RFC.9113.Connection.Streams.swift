internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    struct Streams {

        private let role: Role

        private var entries: [IETF.RFC.`9113`.Stream.ID: Entry]

        private(set) var local: UInt32

        private(set) var remote: UInt32

        private(set) var reserved: UInt32

        init(role: Role) {
            self.role = role
            self.entries = [:]
            self.local = 0
            self.remote = 0
            self.reserved = 0
        }
    }
}

extension IETF.RFC.`9113`.Connection.Streams {

    var isEmpty: Bool { entries.isEmpty }

    func isLocal(_ id: IETF.RFC.`9113`.Stream.ID) -> Bool {
        id.isServerInitiated == (role == .server)
    }

    subscript(id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Connection.Entry? {
        get { entries[id] }
        set {
            if let old = entries[id] {
                count(old.state, of: id) { $0 -= 1 }
            }
            let kept = newValue?.state == .closed ? nil : newValue
            entries[id] = kept
            if let kept {
                count(kept.state, of: id) { $0 += 1 }
            }
        }
    }

    private mutating func count(
        _ state: IETF.RFC.`9113`.Stream.State,
        of id: IETF.RFC.`9113`.Stream.ID,
        _ change: (inout UInt32) -> Void
    ) {
        if state == .reservedRemote {
            change(&reserved)
        } else if state.isActive {
            if isLocal(id) {
                change(&local)
            } else {
                change(&remote)
            }
        }
    }

    mutating func removeLocal(after last: IETF.RFC.`9113`.Stream.ID) -> [IETF.RFC.`9113`.Stream.ID] {
        remove(entries.keys.filter { $0 > last && isLocal($0) })
    }

    mutating func removeRemote(after last: IETF.RFC.`9113`.Stream.ID) {
        _ = remove(entries.keys.filter { $0 > last && !isLocal($0) })
    }

    private mutating func remove(_ ids: [IETF.RFC.`9113`.Stream.ID]) -> [IETF.RFC.`9113`.Stream.ID] {
        for id in ids {
            self[id] = nil
        }
        return ids.sorted()
    }

    mutating func shiftSending(by change: Int64) throws(IETF.RFC.`9113`.Frame.Error) {
        for id in Array(entries.keys) {
            guard var entry = entries[id] else { continue }
            guard let window = entry.sending.adding(change) else { throw .connection(.flowControl, .window) }
            entry.sending = window
            entries[id] = entry
        }
    }

    mutating func shiftReceiving(by change: Int64) throws(IETF.RFC.`9113`.Frame.Error) {
        for id in Array(entries.keys) {
            guard var entry = entries[id] else { continue }
            guard let window = entry.receiving.adding(change) else { throw .connection(.flowControl, .window) }
            entry.receiving = window
            entries[id] = entry
        }
    }
}
