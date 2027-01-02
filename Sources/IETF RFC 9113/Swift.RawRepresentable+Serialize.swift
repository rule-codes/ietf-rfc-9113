public import Binary
public import Byte
internal import IETF_RFC

extension Swift.RawRepresentable where RawValue: FixedWidthInteger {

    @inlinable
    func serialize<Output: RangeReplaceableCollection<Byte>>(into output: inout Output) {
        let value = self.rawValue
        value.bytes(into: &output, endianness: .big)
    }
}
