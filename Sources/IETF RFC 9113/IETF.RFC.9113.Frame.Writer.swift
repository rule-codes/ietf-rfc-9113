public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Writer: Hashable, Sendable {

        public let maximum: Size

        public init(maximum: Size = .initial) {
            self.maximum = maximum
        }
    }
}

extension IETF.RFC.`9113`.Frame.Writer {

    public func write(
        _ frame: IETF.RFC.`9113`.Frame,
        into output: inout [Byte]
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        try frame.validate()
        var payload: [Byte] = []
        frame.serialize(payload: &payload)
        guard
            let length = UInt32(exactly: payload.count).flatMap(IETF.RFC.`9113`.Frame.Size.init(rawValue:)),
            length <= maximum
        else { throw .connection(.frameSize, .size) }
        IETF.RFC.`9113`.Frame.Header(length: length, kind: frame.kind, flags: frame.flags, stream: frame.stream)
            .serialize(into: &output)
        output.append(contentsOf: payload)
    }
}
