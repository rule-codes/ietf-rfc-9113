internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    struct Closures {

        private var local: Ring

        private var remote: Ring

        private var forgottenClient: IETF.RFC.`9113`.Stream.ID

        private var forgottenServer: IETF.RFC.`9113`.Stream.ID

        init(maximum: UInt16) {
            self.local = Ring(maximum: Int(maximum))
            self.remote = Ring(maximum: Int(maximum))
            self.forgottenClient = .connection
            self.forgottenServer = .connection
        }
    }
}

extension IETF.RFC.`9113`.Connection.Closures {

    subscript(id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Stream.Closure? {
        local[id] ?? remote[id] ?? (isForgotten(id) ? nil : .ended)
    }

    func isForgotten(_ id: IETF.RFC.`9113`.Stream.ID) -> Bool {
        id <= (id.isServerInitiated ? forgottenServer : forgottenClient)
    }

    mutating func insert(_ id: IETF.RFC.`9113`.Stream.ID, _ closure: IETF.RFC.`9113`.Stream.Closure) {
        insert(Record(first: id, last: id, closure: closure))
    }

    mutating func skip(from last: IETF.RFC.`9113`.Stream.ID, to id: IETF.RFC.`9113`.Stream.ID) {
        let first = last == .connection ? (id.isServerInitiated ? .two : .one) : last.next
        guard let first, first < id, let last = id.previous else { return }
        insert(Record(first: first, last: last, closure: .skipped))
    }

    private mutating func insert(_ record: Record) {
        let forgotten =
            switch record.closure {
            case .resetLocal, .goawayLocal, .refused: local.insert(record)
            case .ended, .resetRemote, .goawayRemote, .skipped: remote.insert(record)
            }
        if let forgotten { forget(forgotten) }
    }

    private mutating func forget(_ record: Record) {
        if record.last.isServerInitiated {
            forgottenServer = max(forgottenServer, record.last)
        } else {
            forgottenClient = max(forgottenClient, record.last)
        }
    }
}
