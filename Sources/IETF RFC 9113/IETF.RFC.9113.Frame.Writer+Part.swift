public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Writer {

    @inlinable
    public func open<Payload, Output: RangeReplaceableCollection<Byte>>(
        _ part: IETF.RFC.`9113`.Frame.Part<Payload>,
        into output: inout Output
    ) throws(IETF.RFC.`9113`.Frame.Error) -> Mark {
        try part.validate()
        let position = output.count
        prefix(part, length: .empty, into: &output)
        return Mark(position: position, padding: part.padding)
    }

    @inlinable
    public func close<Output: RangeReplaceableCollection<Byte> & MutableCollection>(
        _ mark: Mark,
        into output: inout Output
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        pad(mark.padding, into: &output)
        let length = output.count - mark.position - IETF.RFC.`9113`.Frame.Header.count
        var index = output.index(output.startIndex, offsetBy: mark.position)
        guard length <= maximum.count else {
            output.removeSubrange(index..<output.endIndex)
            throw .connection(.frameSize, .size)
        }
        var shift = 16
        while shift >= 0 {
            output[index] = Byte(bitPattern: UInt8(truncatingIfNeeded: length >> shift))
            output.formIndex(after: &index)
            shift -= 8
        }
    }

    @inlinable
    public func write<
        Payload: Swift.Sequence<Byte>,
        Output: RangeReplaceableCollection<Byte> & MutableCollection
    >(
        _ part: IETF.RFC.`9113`.Frame.Part<Payload>,
        into output: inout Output
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        let mark = try open(part, into: &output)
        output.append(contentsOf: part.payload)
        try close(mark, into: &output)
    }

    @inlinable
    public func announce<Output: RangeReplaceableCollection<Byte>>(
        _ part: IETF.RFC.`9113`.Frame.Part<Int>,
        into output: inout Output
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        try part.validate()
        let fixed =
            switch part {
            case .data(_, _, _, let padding): padding.size
            case .headers(_, _, _, _, let priority, let padding): padding.size + (priority == nil ? 0 : 5)
            case .promise(_, _, _, _, let padding): padding.size + 4
            case .goaway: 8
            case .continuation, .unknown: 0
            }
        guard part.payload >= 0, part.payload <= maximum.count - fixed else {
            throw .connection(.frameSize, .size)
        }
        let length = IETF.RFC.`9113`.Frame.Size(discardingHigh: UInt32(truncatingIfNeeded: part.payload + fixed))
        prefix(part, length: length, into: &output)
    }

    @inlinable
    public func pad<Output: RangeReplaceableCollection<Byte>>(
        _ padding: IETF.RFC.`9113`.Frame.Padding?,
        into output: inout Output
    ) {
        var count = padding?.count ?? 0
        while count > 0 {
            output.append(Byte(bitPattern: 0))
            count -= 1
        }
    }

    @inlinable
    func prefix<Payload, Output: RangeReplaceableCollection<Byte>>(
        _ part: IETF.RFC.`9113`.Frame.Part<Payload>,
        length: IETF.RFC.`9113`.Frame.Size,
        into output: inout Output
    ) {
        IETF.RFC.`9113`.Frame.Header(length: length, kind: part.kind, flags: part.flags, stream: part.stream)
            .serialize(into: &output)
        part.padding?.serialize(into: &output)
        switch part {
        case .headers(_, _, _, _, let priority, _):
            priority?.serialize(into: &output)

        case .promise(_, let promised, _, _, _):
            promised.serialize(into: &output)

        case .goaway(let last, let code, _):
            last.serialize(into: &output)
            code.serialize(into: &output)

        case .data, .continuation, .unknown:
            break
        }
    }
}
