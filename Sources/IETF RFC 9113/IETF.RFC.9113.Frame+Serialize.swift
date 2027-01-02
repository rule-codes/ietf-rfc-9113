public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @inlinable
    func serialize<Output: RangeReplaceableCollection<Byte>>(payload: inout Output) {
        switch self {
        case .priority(let priority):
            priority.priority.serialize(into: &payload)

        case .reset(let reset):
            reset.code.serialize(into: &payload)

        case .ping(let ping):
            ping.opaque.serialize(into: &payload)

        case .window(let window):
            window.increment.serialize(into: &payload)

        case .settings, .data, .headers, .promise, .goaway, .continuation, .unknown:
            break
        }
    }
}
