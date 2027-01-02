public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Writer: Hashable {

        public let maximum: Size

        @inlinable
        public init(maximum: Size = .initial) {
            self.maximum = maximum
        }
    }
}

extension IETF.RFC.`9113`.Frame.Writer {

    @inlinable
    public func write<Output: RangeReplaceableCollection<Byte> & MutableCollection>(
        _ frame: IETF.RFC.`9113`.Frame,
        into output: inout Output
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        try frame.validate()
        if let part = frame.part {
            try write(part, into: &output)
            return
        }
        if case .settings(.values(let settings)) = frame {
            try write(settings: settings, into: &output)
            return
        }
        let position = output.count
        IETF.RFC.`9113`.Frame.Header(length: .empty, kind: frame.kind, flags: frame.flags, stream: frame.stream)
            .serialize(into: &output)
        frame.serialize(payload: &output)
        try close(Mark(position: position, padding: nil), into: &output)
    }

    @inlinable
    public func write<
        Settings: Swift.Collection<IETF.RFC.`9113`.Setting>,
        Output: RangeReplaceableCollection<Byte> & MutableCollection
    >(
        settings: Settings,
        into output: inout Output
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        for setting in settings {
            try setting.validate()
        }
        let position = output.count
        IETF.RFC.`9113`.Frame.Header(length: .empty, kind: .settings, flags: [], stream: .connection)
            .serialize(into: &output)
        for setting in settings {
            setting.serialize(into: &output)
        }
        try close(Mark(position: position, padding: nil), into: &output)
    }
}
