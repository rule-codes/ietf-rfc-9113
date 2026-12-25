internal import Binary
internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Size {

    var count: Int {
        Int(self.rawValue)
    }

    func serialize(length output: inout [Byte]) {
        let octets: [Byte] = RawValue.bytes(self.rawValue, endianness: .big)
        output.append(contentsOf: octets.dropFirst())
    }
}
