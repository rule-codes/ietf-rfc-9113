internal import Binary
internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Size {

    var count: Int {
        Int(self.rawValue)
    }

    func serialize<Output: RangeReplaceableCollection<Byte>>(length output: inout Output) {
        output.append(Byte(bitPattern: UInt8(truncatingIfNeeded: self.rawValue >> 16)))
        UInt16(truncatingIfNeeded: self.rawValue).bytes(into: &output, endianness: .big)
    }
}
