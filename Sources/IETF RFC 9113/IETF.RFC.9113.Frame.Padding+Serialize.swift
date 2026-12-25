internal import Byte
internal import IETF_RFC

extension Swift.Optional where Wrapped == IETF.RFC.`9113`.Frame.Padding {

    var size: Int {
        self.map { $0.count + 1 } ?? 0
    }

    func serialize(length output: inout [Byte]) {
        guard let self else { return }
        self.serialize(into: &output)
    }

    func serialize(zeros output: inout [Byte]) {
        guard let self else { return }
        output.append(contentsOf: repeatElement(Byte(bitPattern: 0), count: self.count))
    }
}

extension IETF.RFC.`9113`.Frame.Padding {

    var count: Int {
        Int(self.rawValue)
    }
}
