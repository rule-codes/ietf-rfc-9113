internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Stream.Priority {

    init(_ bytes: borrowing Swift.Span<Byte>, at offset: Int) {
        let word = bytes.word(at: offset)
        self.init(
            dependency: IETF.RFC.`9113`.Stream.ID(discardingReserved: word),
            weight: Weight(rawValue: bytes[offset + 4].bitPattern),
            exclusivity: word & 0x8000_0000 == 0 ? .shared : .exclusive
        )
    }

    func serialize(into output: inout [Byte]) {
        dependency.serialize(into: &output, exclusivity: exclusivity)
        weight.serialize(into: &output)
    }
}
