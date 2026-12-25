internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    struct Resets {

        private let maximum: UInt16

        private var recent: [IETF.RFC.`9113`.Stream.ID]

        private var evicted: IETF.RFC.`9113`.Stream.ID

        init(maximum: UInt16) {
            self.maximum = maximum
            self.recent = []
            self.evicted = .connection
        }
    }
}

extension IETF.RFC.`9113`.Connection.Resets {

    mutating func insert(_ id: IETF.RFC.`9113`.Stream.ID) {
        recent.append(id)
        if recent.count > maximum {
            evicted = max(evicted, recent.removeFirst())
        }
    }

    func contains(_ id: IETF.RFC.`9113`.Stream.ID) -> Bool {
        id <= evicted || recent.contains(id)
    }
}
