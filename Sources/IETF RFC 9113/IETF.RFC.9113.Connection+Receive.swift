public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    public mutating func receive(
        _ bytes: borrowing Swift.Span<Byte>,
        at elapsed: Duration
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        if let ended { throw ended }
        tally.advance(to: elapsed, period: limits.period)
        do throws(IETF.RFC.`9113`.Frame.Error) {
            return try step(bytes)
        } catch {
            ended = error
            let last = min(state.goawaySent ?? .largest, state.lastRemote)
            state.goawaySent = last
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
        if state.arriving == .preface { return try preface(bytes) }
        let reader = IETF.RFC.`9113`.Frame.Reader(maximum: local.maximumFrameSize)
        guard let reading = try reader.read(bytes) else { return nil }
        if state.arriving == .settings {
            guard case .frame(.settings(.values), _) = reading else { throw .connection(.protocol, .preface) }
        }
        let block = try assembly.accept(reading)
        let whole = reading.count
        let count = min(whole, bytes.count)
        discarding = whole > bytes.count ? whole - bytes.count : 0
        do throws(IETF.RFC.`9113`.Frame.Error) {
            let event: Event? =
                switch reading {
                case .refused(let error, let header): try refused(error, header)
                case .frame(let frame, _): try receive(block?.start ?? frame, block?.fragment)
                }
            return Step(count: count, event: event)
        } catch {
            guard case .stream(let id) = error.scope else { throw error }
            return Step(count: count, event: try refuse(id, error))
        }
    }

    private mutating func preface(_ bytes: borrowing Swift.Span<Byte>) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        let preface = Self.preface
        for (position, octet) in preface.enumerated() {
            guard position < bytes.count else { return nil }
            guard bytes[position] == octet else { throw .connection(.protocol, .preface) }
        }
        _ = try state.receive(.preface)
        return Step(count: preface.count, event: nil)
    }

    private mutating func receive(
        _ frame: IETF.RFC.`9113`.Frame,
        _ block: [Byte]?
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Event? {
        switch frame {
        case .data(let data):
            return try receive(data)

        case .headers(let headers):
            return try block.flatMap { block throws(IETF.RFC.`9113`.Frame.Error) in try receive(headers, decode(block)) }

        case .promise(let promise):
            return try block.flatMap { block throws(IETF.RFC.`9113`.Frame.Error) in try receive(promise, decode(block)) }

        case .continuation:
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
            guard case .goaway(let closed) = try state.receive(.goaway(last: goaway.last)) else { return nil }
            return .goaway(goaway, unprocessed: closed)

        case .window(let window):
            guard case .window(let id, _) = try state.receive(.window(window.stream, window.increment)) else {
                return nil
            }
            return .window(id)

        case .unknown(let unknown):
            try tally.add(.empties, within: limits)
            return .unknown(unknown)
        }
    }
}
