public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Reader.Cursor {

    public func header(in bytes: borrowing Swift.Span<Byte>) -> IETF.RFC.`9113`.Frame.Header? {
        stage == .header ? IETF.RFC.`9113`.Frame.Header(bytes) : nil
    }

    public mutating func read(
        _ bytes: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        switch stage {
        case .preface(let matched):
            return try preface(bytes, matched: matched)

        case .header:
            return try header(bytes)

        case .data(let header, let remaining, let padding, let uncounted):
            guard !bytes.isEmpty else { return nil }
            return content(
                header,
                in: 0..<Swift.min(remaining, bytes.count),
                remaining: remaining,
                padding: padding,
                uncounted: uncounted
            )

        case .discarding(let outstanding):
            guard !bytes.isEmpty else { return nil }
            let count = Swift.min(outstanding, bytes.count)
            discard(outstanding - count)
            return Step(count: count, event: nil)
        }
    }

    private mutating func preface(
        _ bytes: borrowing Swift.Span<Byte>,
        matched: Int
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        guard !bytes.isEmpty else { return nil }
        var count = 0
        for octet in IETF.RFC.`9113`.Connection.opening.utf8.dropFirst(matched) {
            guard count < bytes.count else {
                stage = .preface(matched: matched + count)
                return Step(count: count, event: nil)
            }
            guard bytes[count].bitPattern == octet else { throw .connection(.protocol, .preface) }
            count += 1
        }
        stage = .header
        return Step(count: count, event: .preface)
    }

    private mutating func header(
        _ bytes: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        guard let header = IETF.RFC.`9113`.Frame.Header(bytes) else { return nil }
        let start = IETF.RFC.`9113`.Frame.Header.count
        let length = header.length.count
        if let refusal = try reader.refusal(oversized: header) {
            discard(length)
            return Step(count: start, event: .refused(refusal, header))
        }
        if header.kind == .data { return try data(header, bytes) }
        let end = start + length
        guard bytes.count >= end else {
            try overlong(header, paddingAt: start, in: bytes)
            return nil
        }
        do throws(IETF.RFC.`9113`.Frame.Error) {
            let payload = bytes.extracting(start..<end)
            if let part = try IETF.RFC.`9113`.Frame.Part<Swift.Range<Int>>(header, payload: payload) {
                let placed = part.map { $0.lowerBound + start..<$0.upperBound + start }
                return Step(count: end, event: .part(placed, header))
            }
            if header.kind == .settings, !header.flags.contains(.acknowledgement) {
                try IETF.RFC.`9113`.Frame.Settings.validate(header, payload)
                return Step(count: end, event: .settings(start..<end, header))
            }
            let frame = try IETF.RFC.`9113`.Frame(header, payload: payload)
            return Step(count: end, event: .frame(frame, header))
        } catch {
            guard error.scope != .connection else { throw error }
            return Step(count: end, event: .refused(error, header))
        }
    }

    private func overlong(
        _ header: IETF.RFC.`9113`.Frame.Header,
        paddingAt start: Int,
        in bytes: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        guard header.kind == .headers || header.kind == .promise, header.flags.contains(.padded) else { return }
        guard header.stream != .connection, let octet = bytes.octet(at: start) else { return }
        let padding: IETF.RFC.`9113`.Frame.Padding? = IETF.RFC.`9113`.Frame.Padding(rawValue: octet.bitPattern)
        guard padding.size <= header.length.count else { throw .connection(.protocol, .padding) }
    }

    private mutating func data(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ bytes: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Step? {
        guard header.stream != .connection else { throw .connection(.protocol, .identifier) }
        var start = IETF.RFC.`9113`.Frame.Header.count
        let length = header.length.count
        var padding: IETF.RFC.`9113`.Frame.Padding?
        if header.flags.contains(.padded) {
            guard length > 0 else {
                return Step(count: start, event: .refused(.stream(header.stream, .frameSize, .size), header))
            }
            guard let octet = bytes.octet(at: start) else { return nil }
            padding = IETF.RFC.`9113`.Frame.Padding(rawValue: octet.bitPattern)
            guard padding.size <= length else { throw .connection(.protocol, .padding) }
            start += 1
        }
        let remaining = length - padding.size
        return content(
            header,
            in: start..<start + Swift.min(remaining, bytes.count - start),
            remaining: remaining,
            padding: padding,
            uncounted: length
        )
    }

    private mutating func content(
        _ header: IETF.RFC.`9113`.Frame.Header,
        in range: Swift.Range<Int>,
        remaining: Int,
        padding: IETF.RFC.`9113`.Frame.Padding?,
        uncounted: Int
    ) -> Step {
        let left = remaining - range.count
        guard left == 0 || !range.isEmpty else {
            stage = .data(header, remaining: remaining, padding: padding, uncounted: uncounted)
            return Step(count: range.upperBound, event: nil)
        }
        if left == 0 {
            discard(padding?.count ?? 0)
        } else {
            stage = .data(header, remaining: left, padding: padding, uncounted: 0)
        }
        let part = IETF.RFC.`9113`.Frame.Part.data(
            stream: header.stream,
            payload: range,
            end: left == 0 && header.flags.contains(.endStream) ? .ended : .open,
            padding: left == 0 ? padding : nil
        )
        return Step(
            count: range.upperBound,
            event: .data(part, header, flowControlled: uncounted, remaining: left)
        )
    }

    private mutating func discard(_ count: Int) {
        stage = count > 0 ? .discarding(count) : .header
    }
}
