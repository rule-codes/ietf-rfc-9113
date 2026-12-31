public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Writer: Hashable {

        public let maximum: Size

        public init(maximum: Size = .initial) {
            self.maximum = maximum
        }
    }
}

extension IETF.RFC.`9113`.Frame.Writer {

    public func write<Output: RangeReplaceableCollection<Byte> & MutableCollection>(
        _ frame: IETF.RFC.`9113`.Frame,
        into output: inout Output
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        try frame.validate()
        if let part = frame.part {
            try write(part, into: &output)
            return
        }
        let position = output.count
        IETF.RFC.`9113`.Frame.Header(length: .empty, kind: frame.kind, flags: frame.flags, stream: frame.stream)
            .serialize(into: &output)
        frame.serialize(payload: &output)
        try close(Mark(position: position, padding: nil), into: &output)
    }
}
