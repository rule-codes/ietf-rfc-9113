internal import IETF_RFC

extension Swift.Optional where Wrapped == IETF.RFC.`9113`.Frame.Padding {

    var size: Int {
        self.map { $0.count + 1 } ?? 0
    }
}

extension IETF.RFC.`9113`.Frame.Padding {

    var count: Int {
        Int(self.rawValue)
    }
}
