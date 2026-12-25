internal import Binary
internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Stream.ID {

    func serialize(into output: inout [Byte], exclusivity: IETF.RFC.`9113`.Stream.Priority.Exclusivity) {
        let mark: UInt32 = exclusivity == .exclusive ? 0x8000_0000 : 0
        output.append(contentsOf: RawValue.bytes(self.rawValue | mark, endianness: .big) as [Byte])
    }
}
