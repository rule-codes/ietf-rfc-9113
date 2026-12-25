internal import Binary
internal import Byte

extension Swift.RawRepresentable where RawValue: FixedWidthInteger {

    func serialize(into output: inout [Byte]) {
        output.append(contentsOf: RawValue.bytes(self.rawValue, endianness: .big) as [Byte])
    }
}
