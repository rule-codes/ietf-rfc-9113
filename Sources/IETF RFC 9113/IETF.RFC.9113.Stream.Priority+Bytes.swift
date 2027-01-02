public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Stream.Priority {

    init?(_ bytes: borrowing Swift.Span<Byte>, at offset: UInt8) {
        guard let word = bytes.word(at: Int(offset)), let weight = bytes.octet(at: Int(offset) + 4) else { return nil }
        self.init(
            dependency: IETF.RFC.`9113`.Stream.ID(discardingReserved: word),
            weight: Weight(rawValue: weight.bitPattern),
            exclusivity: word & 0x8000_0000 == 0 ? .shared : .exclusive
        )
    }

    @inlinable
    func serialize<Output: RangeReplaceableCollection<Byte>>(into output: inout Output) {
        dependency.serialize(into: &output, exclusivity: exclusivity)
        weight.serialize(into: &output)
    }
}
