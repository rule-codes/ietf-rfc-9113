public import Binary
public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Stream.ID {

    @inlinable
    func serialize<Output: RangeReplaceableCollection<Byte>>(
        into output: inout Output,
        exclusivity: IETF.RFC.`9113`.Stream.Priority.Exclusivity
    ) {
        let mark: UInt32 = exclusivity == .exclusive ? 0x8000_0000 : 0
        (self.rawValue | mark).bytes(into: &output, endianness: .big)
    }
}
