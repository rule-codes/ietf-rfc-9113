internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Padding {

    static func strip(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>,
        fixed: Int,
        tooShort: IETF.RFC.`9113`.Frame.Error
    ) throws(IETF.RFC.`9113`.Frame.Error) -> (padding: Self?, start: UInt8, content: Int, end: Int) {
        let padded = header.flags.contains(.padded)
        let start: UInt8 = padded ? 1 : 0
        let content = Int(start) + fixed
        guard payload.count >= content else { throw tooShort }
        let padding = padded ? payload.octet(at: 0).map { Self(rawValue: $0.bitPattern) } : nil
        let end = payload.count - Int(padding?.rawValue ?? 0)
        guard end >= content else { throw .connection(.protocol, .padding) }
        return (padding, start, content, end)
    }
}
