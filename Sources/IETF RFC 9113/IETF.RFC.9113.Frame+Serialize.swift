internal import Binary
internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    func serialize(payload: inout [Byte]) {
        switch self {
        case .data(let data):
            data.padding.serialize(length: &payload)
            payload.append(contentsOf: data.bytes)
            data.padding.serialize(zeros: &payload)

        case .headers(let headers):
            headers.padding.serialize(length: &payload)
            headers.priority?.serialize(into: &payload)
            payload.append(contentsOf: headers.fragment)
            headers.padding.serialize(zeros: &payload)

        case .priority(let priority):
            priority.priority.serialize(into: &payload)

        case .reset(let reset):
            reset.code.serialize(into: &payload)

        case .settings(.values(let settings)):
            for setting in settings {
                setting.identifier.serialize(into: &payload)
                setting.value.bytes(into: &payload, endianness: .big)
            }

        case .settings(.acknowledgement):
            break

        case .promise(let promise):
            promise.padding.serialize(length: &payload)
            promise.promised.serialize(into: &payload)
            payload.append(contentsOf: promise.fragment)
            promise.padding.serialize(zeros: &payload)

        case .ping(let ping):
            ping.opaque.serialize(into: &payload)

        case .goaway(let goaway):
            goaway.last.serialize(into: &payload)
            goaway.code.serialize(into: &payload)
            payload.append(contentsOf: goaway.debug)

        case .window(let window):
            window.increment.serialize(into: &payload)

        case .continuation(let continuation):
            payload.append(contentsOf: continuation.fragment)

        case .unknown(let unknown):
            payload.append(contentsOf: unknown.bytes)
        }
    }
}
