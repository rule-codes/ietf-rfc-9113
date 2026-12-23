import IETF_RFC_9110

extension IETF.RFC.`9110`.Status {

    init(_ checked: IETF.RFC.`9113`.Field.Section.Checked) throws(IETF.RFC.`9113`.Error) {
        let text = try checked.required(.status)
        guard text.utf8.count == 3,
            text.utf8.first != UInt8(ascii: "0"),
            text.utf8.allSatisfy({ (0x30...0x39).contains($0) }),
            let code = Int(text)
        else {
            throw .invalid(.status, value: text)
        }
        guard code != 101 else { throw .switchingProtocols }
        self.init(code)
    }
}
