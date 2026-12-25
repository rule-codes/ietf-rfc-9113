internal import Binary
internal import Byte

extension Swift.Span where Element == Byte {

    func word(at offset: Int) -> UInt32 {
        UInt32(extracting(offset..<offset + 4), endianness: .big) ?? 0
    }

    func bytes(in range: Range<Int>) -> [Byte] {
        var bytes: [Byte] = []
        bytes.reserveCapacity(range.count)
        for position in range {
            bytes.append(self[position])
        }
        return bytes
    }
}
