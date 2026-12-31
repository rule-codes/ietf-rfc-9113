internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    init(
        _ header: Header,
        payload: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) {
        if let part = try Part<Swift.Range<Int>>(header, payload: payload) {
            var content: [Byte] = []
            content.reserveCapacity(part.payload.count)
            for position in part.payload {
                content.append(payload[position])
            }
            self.init(part.map { _ in content })
            return
        }
        self =
            switch header.kind {
            case .priority: .priority(try Priority(header, payload))
            case .reset: .reset(try Reset(header, payload))
            case .settings: .settings(try Settings(header, payload))
            case .ping: .ping(try Ping(header, payload))
            default: .window(try Window(header, payload))
            }
    }
}
