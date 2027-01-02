internal import IETF_RFC

extension IETF.RFC.`9113`.Connection.Closures {

    struct Ring {

        private let maximum: Int

        private var records: [Record]

        private var oldest: Int

        init(maximum: Int) {
            self.maximum = maximum
            self.records = []
            self.oldest = 0
        }
    }
}

extension IETF.RFC.`9113`.Connection.Closures.Ring {

    subscript(id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Stream.Closure? {
        records.first { record in
            record.first <= id && id <= record.last && record.first.isServerInitiated == id.isServerInitiated
        }?.closure
    }

    mutating func insert(_ record: IETF.RFC.`9113`.Connection.Closures.Record) -> IETF.RFC.`9113`.Connection.Closures.Record? {
        if let index = records.firstIndex(where: { $0.first == record.first && $0.last == record.last }) {
            records[index] = record
            return nil
        }
        guard maximum > 0 else { return record }
        guard records.count == maximum else {
            records.append(record)
            return nil
        }
        let forgotten = records[oldest]
        records[oldest] = record
        oldest = (oldest + 1) % maximum
        return forgotten
    }
}
