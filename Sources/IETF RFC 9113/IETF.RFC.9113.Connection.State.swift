public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    public struct State {

        public let role: Role

        public private(set) var local: IETF.RFC.`9113`.Settings

        public private(set) var remote: IETF.RFC.`9113`.Settings

        public private(set) var announced: IETF.RFC.`9113`.Settings

        public internal(set) var lastLocal: IETF.RFC.`9113`.Stream.ID

        public internal(set) var lastRemote: IETF.RFC.`9113`.Stream.ID

        public internal(set) var goawaySent: IETF.RFC.`9113`.Stream.ID?

        public internal(set) var goawayReceived: IETF.RFC.`9113`.Stream.ID?

        var opening: Opening

        var arriving: Opening

        var streams: Streams

        var closures: Closures

        var sending: IETF.RFC.`9113`.Window

        var receiving: IETF.RFC.`9113`.Window

        var isForgiving: Bool

        private var pending: [[IETF.RFC.`9113`.Setting]]

        private var owed: UInt

        public init(role: Role, remembered: UInt16 = 256) {
            self.role = role
            self.local = IETF.RFC.`9113`.Settings()
            self.remote = IETF.RFC.`9113`.Settings()
            self.announced = IETF.RFC.`9113`.Settings()
            self.lastLocal = .connection
            self.lastRemote = .connection
            self.goawaySent = nil
            self.goawayReceived = nil
            self.opening = role == .client ? .preface : .settings
            self.arriving = role == .server ? .preface : .settings
            self.streams = Streams(role: role)
            self.closures = Closures(maximum: remembered)
            self.sending = .initial
            self.receiving = .initial
            self.isForgiving = false
            self.pending = []
            self.owed = 0
        }
    }
}

extension IETF.RFC.`9113`.Connection.State {

    public subscript(id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Stream.State {
        if let entry = streams[id] { return entry.state }
        return id > (streams.isLocal(id) ? lastLocal : lastRemote) ? .idle : .closed
    }

    public func closure(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Stream.Closure? {
        guard self[id] == .closed else { return nil }
        let closure = closures[id]
        guard isPastGoaway(id), closure == nil || closure == .ended || closure == .skipped else { return closure }
        return streams.isLocal(id) ? .goawayRemote : .goawayLocal
    }

    public func sendingWindow(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Window? {
        id == .connection ? sending : streams[id]?.sending
    }

    public func receivingWindow(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Window? {
        id == .connection ? receiving : streams[id]?.receiving
    }

    public var next: IETF.RFC.`9113`.Stream.ID? {
        lastLocal == .connection ? (role == .client ? .one : .two) : lastLocal.next
    }

    public var isDrained: Bool {
        streams.isEmpty
    }

    public var isFinished: Bool {
        switch role {
        case .client: isDrained && goawayReceived != nil
        case .server: isDrained && goawaySent.map { $0 <= lastRemote } ?? false
        }
    }
}

extension IETF.RFC.`9113`.Connection.State {

    mutating func receive(_ settings: [IETF.RFC.`9113`.Setting]) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        if role == .client, let push = settings.first(where: { $0.identifier == .enablePush && $0.value != 0 }) {
            throw .connection(.protocol, .setting(push))
        }
        let old = remote
        try remote.apply(settings)
        try streams.shiftSending(by: Int64(remote.initialWindowSize) - Int64(old.initialWindowSize))
        owed += 1
        return .settings(settings, from: old, to: remote)
    }

    mutating func receiveAcknowledgement() throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard !pending.isEmpty else { throw .connection(.protocol, .acknowledgement) }
        let settings = pending.removeFirst()
        let old = local
        try local.apply(settings)
        try streams.shiftReceiving(by: Int64(local.initialWindowSize) - Int64(old.initialWindowSize))
        return .settings(settings, from: old, to: local)
    }

    mutating func send(_ settings: [IETF.RFC.`9113`.Setting]) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard role == .client || !settings.contains(where: { $0.identifier == .enablePush && $0.value != 0 }) else {
            throw .connection(.protocol, .role)
        }
        try announced.apply(settings)
        pending.append(settings)
        return .none
    }

    mutating func sendAcknowledgement() throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Connection.Change {
        guard owed > 0 else { throw .connection(.protocol, .acknowledgement) }
        owed -= 1
        return .none
    }
}

extension IETF.RFC.`9113`.Connection.State: Swift.Sendable {}
