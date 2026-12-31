internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    struct Closures {

        private let maximum: Int

        private var records: [Record]

        private var oldest: Int

        private var forgottenClient: IETF.RFC.`9113`.Stream.ID

        private var forgottenServer: IETF.RFC.`9113`.Stream.ID

        init(maximum: UInt16) {
            self.maximum = Int(maximum)
            self.records = []
            self.oldest = 0
            self.forgottenClient = .connection
            self.forgottenServer = .connection
        }
    }
}

extension IETF.RFC.`9113`.Connection.Closures {

    subscript(id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Stream.Closure? {
        let record = records.first { record in
            record.first <= id && id <= record.last && record.first.isServerInitiated == id.isServerInitiated
        }
        return record?.closure ?? (isForgotten(id) ? nil : .ended)
    }

    func isForgotten(_ id: IETF.RFC.`9113`.Stream.ID) -> Bool {
        id <= (id.isServerInitiated ? forgottenServer : forgottenClient)
    }

    mutating func insert(_ id: IETF.RFC.`9113`.Stream.ID, _ closure: IETF.RFC.`9113`.Stream.Closure) {
        if let index = records.firstIndex(where: { $0.first == id && $0.last == id }) {
            records[index] = Record(first: id, last: id, closure: closure)
        } else {
            insert(Record(first: id, last: id, closure: closure))
        }
    }

    mutating func skip(from last: IETF.RFC.`9113`.Stream.ID, to id: IETF.RFC.`9113`.Stream.ID) {
        let first = last == .connection ? (id.isServerInitiated ? .two : .one) : last.next
        guard let first, first < id, let last = id.previous else { return }
        insert(Record(first: first, last: last, closure: .skipped))
    }

    private mutating func insert(_ record: Record) {
        guard maximum > 0 else { return forget(record) }
        guard records.count == maximum else { return records.append(record) }
        forget(records[oldest])
        records[oldest] = record
        oldest = (oldest + 1) % maximum
    }

    private mutating func forget(_ record: Record) {
        if record.last.isServerInitiated {
            forgottenServer = max(forgottenServer, record.last)
        } else {
            forgottenClient = max(forgottenClient, record.last)
        }
    }
}
