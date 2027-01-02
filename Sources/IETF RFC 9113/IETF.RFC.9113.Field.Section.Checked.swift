import IETF_RFC_9110

extension IETF.RFC.`9113`.Field.Section {

    struct Checked {

        private(set) var pseudo: [IETF.RFC.`9113`.Field.Pseudo: String] = [:]

        private(set) var fields: [IETF.RFC.`9110`.Field] = []

        init(
            _ section: IETF.RFC.`9113`.Field.Section,
            as kind: Kind
        ) throws(IETF.RFC.`9113`.Error) {
            var check = Check(kind)
            fields.reserveCapacity(section.fields.count)
            for field in section.fields {
                if let name = try check.read(name: field.name, value: field.value) {
                    pseudo[name] = field.value
                } else {
                    let name = IETF.RFC.`9110`.Field.Name(unchecked: field.name)
                    fields.append(IETF.RFC.`9110`.Field(name: name, value: IETF.RFC.`9110`.Field.Value(unchecked: field.value)))
                }
            }
            joinCookies()
            try mergeContentLengths()
            try check.finish()
        }
    }
}

extension IETF.RFC.`9113`.Field.Section.Checked {

    func required(_ name: IETF.RFC.`9113`.Field.Pseudo) throws(IETF.RFC.`9113`.Error) -> String {
        guard let value = pseudo[name] else { throw .missing(name) }
        return value
    }

    private mutating func joinCookies() {
        let cookies = fields.filter { $0.name == .cookie }
        guard cookies.count > 1 else { return }
        replace(.cookie, with: cookies.map { $0.value.text }.joined(separator: "; "))
    }

    private mutating func mergeContentLengths() throws(IETF.RFC.`9113`.Error) {
        let values = fields.filter { $0.name == .contentLength }.map(\.value)
        let length: IETF.RFC.`9110`.Content.Length?
        do throws(IETF.RFC.`9110`.Content.Length.Error) {
            length = try IETF.RFC.`9110`.Content.Length(values)
        } catch {
            throw .contentLength(values.map(\.text))
        }
        guard let length else { return }
        replace(.contentLength, with: IETF.RFC.`9110`.Field.Value(contentLength: length).text)
    }

    private mutating func replace(_ name: IETF.RFC.`9110`.Field.Name, with value: String) {
        if let first = fields.firstIndex(where: { $0.name == name }) {
            fields[first] = IETF.RFC.`9110`.Field(name: fields[first].name, value: IETF.RFC.`9110`.Field.Value(unchecked: value))
        }
        var isPast = false
        fields.removeAll { field in
            guard field.name == name else { return false }
            defer { isPast = true }
            return isPast
        }
    }
}
