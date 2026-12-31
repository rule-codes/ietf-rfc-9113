internal import Binary
internal import Byte

extension Swift.RawRepresentable where RawValue: FixedWidthInteger {

    func serialize<Output: RangeReplaceableCollection<Byte>>(into output: inout Output) {
        let value = self.rawValue
        value.bytes(into: &output, endianness: .big)
    }
}
