public import Binary
public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Setting {

    public static var count: Int { 6 }

    public init?(_ bytes: borrowing Swift.Span<Byte>) {
        self.init(bytes, at: 0)
    }

    init?(_ bytes: borrowing Swift.Span<Byte>, at offset: Int) {
        guard let identifier = bytes.word(at: offset), let value = bytes.word(at: offset + 2) else { return nil }
        self.init(
            identifier: Identifier(rawValue: UInt16(truncatingIfNeeded: identifier >> 16)),
            value: value
        )
    }

    @inlinable
    func serialize<Output: RangeReplaceableCollection<Byte>>(into output: inout Output) {
        identifier.serialize(into: &output)
        value.bytes(into: &output, endianness: .big)
    }
}
