public import Byte
internal import Cardinal
public import IETF_RFC
internal import IETF_RFC_7541
internal import Index

extension IETF.RFC.`9113` {

    public struct Connection {

        public let role: Role

        public let limits: Limits

        public internal(set) var local: Settings

        public internal(set) var remote: Settings

        public internal(set) var output: [Byte]

        var stage: Stage

        var announced: Settings

        var pending: [[Setting]]

        var streams: Streams

        var resets: Resets

        var tally: Tally

        var sending: Window

        var receiving: Window

        var withheld: Int

        var discarding: Int

        var lastLocal: Stream.ID

        var lastRemote: Stream.ID

        var goawaySent: Stream.ID?

        var goawayReceived: Stream.ID?

        var assembly: Field.Block.Assembly

        var decoder: IETF.RFC.`7541`.Decoder

        var encoder: IETF.RFC.`7541`.Encoder

        public init(role: Role, settings: Settings = Settings(), limits: Limits = Limits()) throws(Error) {
            self.role = role
            self.limits = limits
            self.local = Settings()
            self.remote = Settings()
            self.output = []
            self.stage = role == .server ? .preface : .settings
            self.announced = Settings()
            self.pending = []
            self.streams = Streams(role: role)
            self.resets = Resets(maximum: limits.remembered)
            self.tally = Tally()
            self.sending = .initial
            self.receiving = .initial
            self.withheld = 0
            self.discarding = 0
            self.lastLocal = .connection
            self.lastRemote = .connection
            self.goawaySent = nil
            self.goawayReceived = nil
            self.assembly = Field.Block.Assembly(maximum: limits.block, continuations: limits.continuations)
            self.decoder = IETF.RFC.`7541`.Decoder(
                listLimit: Index<Byte>.Count(Cardinal(UInt(settings.maximumHeaderListSize ?? limits.fields)))
            )
            self.encoder = IETF.RFC.`7541`.Encoder(
                capacity: Index<Byte>.Count(Cardinal(UInt(min(limits.table, 4_096))))
            )
            var settings = settings
            settings.maximumConcurrentStreams = settings.maximumConcurrentStreams ?? limits.streams
            if role == .client {
                output.append(contentsOf: Self.preface)
            }
            try update(settings.changes)
        }
    }
}

extension IETF.RFC.`9113`.Connection {

    public static var preface: [Byte] {
        [Byte](utf8: opening)
    }

    static var opening: String { "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n" }

    public var isDrained: Bool {
        streams.isEmpty
    }

    public mutating func takeOutput() -> [Byte] {
        let taken = output
        output = []
        return taken
    }

    public func state(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Stream.State {
        if let entry = streams[id] { return entry.state }
        return id > (streams.isLocal(id) ? lastLocal : lastRemote) ? .idle : .closed
    }

    public func sendingWindow(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Window? {
        id == .connection ? sending : streams[id]?.sending
    }

    public func receivingWindow(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Window? {
        id == .connection ? receiving : streams[id]?.receiving
    }

    mutating func emit(_ frame: IETF.RFC.`9113`.Frame) throws(IETF.RFC.`9113`.Frame.Error) {
        try IETF.RFC.`9113`.Frame.Writer(maximum: remote.maximumFrameSize).write(frame, into: &output)
    }

    func entry(_ state: IETF.RFC.`9113`.Stream.State) -> Entry {
        Entry(
            state: state,
            sending: IETF.RFC.`9113`.Window(available: Int64(remote.initialWindowSize)),
            receiving: IETF.RFC.`9113`.Window(available: Int64(local.initialWindowSize))
        )
    }
}

extension IETF.RFC.`9113`.Connection: Swift.Sendable {}
