internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    struct Tally {

        private var start: Duration

        private var counts: [Flood: UInt32]

        init() {
            self.start = .zero
            self.counts = [:]
        }
    }
}

extension IETF.RFC.`9113`.Connection.Tally {

    mutating func advance(to elapsed: Duration, period: Duration) {
        let (passed, isOver) = elapsed.attoseconds.subtractingReportingOverflow(start.attoseconds)
        guard isOver ? elapsed > start : passed >= period.attoseconds else { return }
        start = elapsed
        counts.removeAll(keepingCapacity: true)
    }

    mutating func add(
        _ flood: IETF.RFC.`9113`.Connection.Flood,
        within limits: IETF.RFC.`9113`.Connection.Limits
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        let count = counts[flood] ?? 0
        guard count < limits.maximum(of: flood) else { throw .connection(.enhanceYourCalm, .flood(flood)) }
        counts[flood] = count + 1
    }
}
