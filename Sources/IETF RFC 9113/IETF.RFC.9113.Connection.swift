public import Byte
internal import Cardinal
public import IETF_RFC
internal import IETF_RFC_7541
internal import Index

extension IETF.RFC.`9113` {

    public struct Connection {

        public let role: Role

        public let limits: Limits

        public internal(set) var output: [Byte]

        var state: State

        var ended: Frame.Error?

        var tally: Tally

        var withheld: Int

        var discarding: Int

        var assembly: Field.Block.Assembly

        var decoder: IETF.RFC.`7541`.Decoder

        var encoder: IETF.RFC.`7541`.Encoder

        public init(role: Role, settings: Settings = Settings(), limits: Limits = Limits()) throws(Error) {
            self.role = role
            self.limits = limits
            self.output = []
            self.state = State(role: role, remembered: limits.remembered)
            self.state.isForgiving = true
            self.ended = nil
            self.tally = Tally()
            self.withheld = 0
            self.discarding = 0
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
                _ = try told(.preface)
                output.append(contentsOf: Self.preface)
            }
            try update(settings.changes(since: Settings()))
        }
    }
}

extension IETF.RFC.`9113`.Connection {

    public static var preface: [Byte] {
        [Byte](utf8: opening)
    }

    static var opening: String { "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n" }

    public var local: IETF.RFC.`9113`.Settings {
        state.local
    }

    public var remote: IETF.RFC.`9113`.Settings {
        state.remote
    }

    public var isDrained: Bool {
        state.isDrained
    }

    public mutating func takeOutput() -> [Byte] {
        let taken = output
        output = []
        return taken
    }

    public func state(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Stream.State {
        state[id]
    }

    public func sendingWindow(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Window? {
        state.sendingWindow(of: id)
    }

    public func receivingWindow(of id: IETF.RFC.`9113`.Stream.ID) -> IETF.RFC.`9113`.Window? {
        state.receivingWindow(of: id)
    }

    mutating func emit(_ frame: IETF.RFC.`9113`.Frame) throws(IETF.RFC.`9113`.Frame.Error) {
        try IETF.RFC.`9113`.Frame.Writer(maximum: remote.maximumFrameSize).write(frame, into: &output)
    }
}

extension IETF.RFC.`9113`.Connection: Swift.Sendable {}
