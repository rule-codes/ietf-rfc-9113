public import Binary
public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Size {

    @inlinable
    var count: Int {
        Int(self.rawValue)
    }

    @inlinable
    func serialize<Output: RangeReplaceableCollection<Byte>>(length output: inout Output) {
        output.append(Byte(bitPattern: UInt8(truncatingIfNeeded: self.rawValue >> 16)))
        UInt16(truncatingIfNeeded: self.rawValue).bytes(into: &output, endianness: .big)
    }
}
