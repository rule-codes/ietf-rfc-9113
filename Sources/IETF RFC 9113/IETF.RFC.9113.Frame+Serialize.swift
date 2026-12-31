internal import Binary
internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    func serialize<Output: RangeReplaceableCollection<Byte>>(payload: inout Output) {
        switch self {
        case .priority(let priority):
            priority.priority.serialize(into: &payload)

        case .reset(let reset):
            reset.code.serialize(into: &payload)

        case .settings(.values(let settings)):
            for setting in settings {
                setting.identifier.serialize(into: &payload)
                setting.value.bytes(into: &payload, endianness: .big)
            }

        case .ping(let ping):
            ping.opaque.serialize(into: &payload)

        case .window(let window):
            window.increment.serialize(into: &payload)

        case .settings(.acknowledgement), .data, .headers, .promise, .goaway, .continuation, .unknown:
            break
        }
    }
}
