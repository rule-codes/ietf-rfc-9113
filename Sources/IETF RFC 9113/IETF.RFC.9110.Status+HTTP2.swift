import IETF_RFC_9110

extension IETF.RFC.`9110`.Status {

    init(_ checked: IETF.RFC.`9113`.Field.Section.Checked) throws(IETF.RFC.`9113`.Error) {
        try self.init(pseudo: checked.required(.status))
        guard self != .switchingProtocols else { throw .switchingProtocols }
    }

    init(pseudo text: String) throws(IETF.RFC.`9113`.Error) {
        guard text.utf8.count == 3,
            text.utf8.first != UInt8(ascii: "0"),
            text.utf8.allSatisfy({ (0x30...0x39).contains($0) }),
            let code = Int(text)
        else {
            throw .invalid(.status, value: text)
        }
        self.init(code)
    }
}
