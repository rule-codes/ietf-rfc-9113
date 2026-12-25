internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Padding {

    static func strip(
        _ header: IETF.RFC.`9113`.Frame.Header,
        _ payload: borrowing Swift.Span<Byte>,
        fixed: Int,
        tooShort: IETF.RFC.`9113`.Frame.Error
    ) throws(IETF.RFC.`9113`.Frame.Error) -> (padding: Self?, content: Range<Int>) {
        let padded = header.flags.contains(.padded)
        let start = padded ? 1 : 0
        guard payload.count >= start + fixed else { throw tooShort }
        let padding = padded ? Self(rawValue: payload[0].bitPattern) : nil
        let end = payload.count - (padding?.count ?? 0)
        guard end >= start + fixed else { throw .connection(.protocol, .padding) }
        return (padding, start..<end)
    }
}
