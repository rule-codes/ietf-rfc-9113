public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    public mutating func receive(
        _ bytes: borrowing Swift.Span<Byte>,
        at elapsed: Duration
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        if case .ended(let error) = stage { throw error }
        tally.advance(to: elapsed, period: limits.period)
        do throws(IETF.RFC.`9113`.Frame.Error) {
            return try step(bytes)
        } catch {
            stage = .ended(error)
            let last = min(goawaySent ?? .largest, lastRemote)
            goawaySent = last
            try emit(.goaway(.init(last: last, code: error.code)))
            throw error
        }
    }

    private mutating func step(_ bytes: borrowing Swift.Span<Byte>) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        guard !bytes.isEmpty else { return nil }
        if discarding > 0 {
            let count = min(discarding, bytes.count)
            discarding -= count
            return Step(count: count, event: nil)
        }
        if case .preface = stage { return try preface(bytes) }
        let reader = IETF.RFC.`9113`.Frame.Reader(maximum: local.maximumFrameSize)
        guard let reading = try reader.read(bytes) else { return nil }
        if case .settings = stage {
            guard case .frame(.settings(.values), _) = reading else { throw .connection(.protocol, .preface) }
            stage = .running
        }
        let block = try assembly.accept(reading)
        let count = min(reading.count, bytes.count)
        discarding = reading.count - count
        let event: Event? =
            switch reading {
            case .refused(let error, let header): try refused(error, header)
            case .frame(let frame, _): if let block { try receive(block) } else { try receive(frame) }
            }
        return Step(count: count, event: event)
    }

    private mutating func preface(_ bytes: borrowing Swift.Span<Byte>) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        let preface = Self.preface
        for index in 0..<min(bytes.count, preface.count) where bytes[index] != preface[index] {
            throw .connection(.protocol, .preface)
        }
        guard bytes.count >= preface.count else { return nil }
        stage = .settings
        return Step(count: preface.count, event: nil)
    }

    private mutating func receive(_ frame: IETF.RFC.`9113`.Frame) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        switch frame {
        case .data(let data):
            return try receive(data)

        case .headers, .promise, .continuation:
            return nil

        case .priority(let priority):
            try tally.add(.empties, within: limits)
            return .priority(priority)

        case .reset(let reset):
            return try receive(reset)

        case .settings(.values(let settings)):
            return try receive(settings)

        case .settings(.acknowledgement):
            return try acknowledge()

        case .ping(let ping):
            try tally.add(.pings, within: limits)
            guard ping.acknowledgement == .requested else { return .pong(ping.opaque) }
            try emit(.ping(.init(opaque: ping.opaque, acknowledgement: .acknowledged)))
            return nil

        case .goaway(let goaway):
            guard goaway.last <= goawayReceived ?? .largest else { throw .connection(.protocol, .goaway) }
            goawayReceived = goaway.last
            return .goaway(goaway, unprocessed: streams.removeLocal(after: goaway.last))

        case .window(let window):
            return try receive(window)

        case .unknown(let unknown):
            try tally.add(.empties, within: limits)
            return .unknown(unknown)
        }
    }
}
