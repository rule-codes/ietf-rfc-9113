internal import Byte

extension Swift.Span where Element == Byte {

    func octet(at offset: Int) -> Byte? {
        guard offset >= 0, offset < count else { return nil }
        return self[offset]
    }

    func word(at offset: Int) -> UInt32? {
        guard
            let first = octet(at: offset),
            let second = octet(at: offset + 1),
            let third = octet(at: offset + 2),
            let fourth = octet(at: offset + 3)
        else { return nil }
        return UInt32(first.bitPattern) << 24 | UInt32(second.bitPattern) << 16
            | UInt32(third.bitPattern) << 8 | UInt32(fourth.bitPattern)
    }

    func bytes(from start: Int = 0, to end: Int) -> [Byte] {
        var bytes: [Byte] = []
        bytes.reserveCapacity(end)
        var position = start
        while position < end, let octet = octet(at: position) {
            bytes.append(octet)
            position += 1
        }
        return bytes
    }
}
