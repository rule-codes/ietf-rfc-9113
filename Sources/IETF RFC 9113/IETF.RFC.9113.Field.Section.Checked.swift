import IETF_RFC_9110

extension IETF.RFC.`9113`.Field.Section {

    struct Checked {

        private(set) var pseudo: [IETF.RFC.`9113`.Field.Pseudo: String] = [:]

        private(set) var fields: [IETF.RFC.`9110`.Field] = []

        init(
            _ section: IETF.RFC.`9113`.Field.Section,
            allowing allowed: Set<IETF.RFC.`9113`.Field.Pseudo>
        ) throws(IETF.RFC.`9113`.Error) {
            fields.reserveCapacity(section.fields.count)
            for field in section.fields {
                if field.name.utf8.first == UInt8(ascii: ":") {
                    try insert(field, allowing: allowed)
                } else {
                    fields.append(try Self.regular(field, inRequest: allowed.contains(.method)))
                }
            }
            joinCookies()
            try mergeContentLengths()
        }
    }
}

extension IETF.RFC.`9113`.Field.Section.Checked {

    func required(_ name: IETF.RFC.`9113`.Field.Pseudo) throws(IETF.RFC.`9113`.Error) -> String {
        guard let value = pseudo[name] else { throw .missing(name) }
        return value
    }

    private mutating func insert(
        _ field: IETF.RFC.`9113`.Field,
        allowing allowed: Set<IETF.RFC.`9113`.Field.Pseudo>
    ) throws(IETF.RFC.`9113`.Error) {
        guard let name = IETF.RFC.`9113`.Field.Pseudo(name: field.name) else {
            throw .undefined(pseudo: field.name)
        }
        guard allowed.contains(name) else { throw .misplaced(name) }
        guard fields.isEmpty else { throw .late(name) }
        guard pseudo[name] == nil else { throw .repeated(name) }
        guard Self.isValid(field.value) else { throw .invalid(name, value: field.value) }
        pseudo[name] = field.value
    }

    private static func regular(
        _ field: IETF.RFC.`9113`.Field,
        inRequest: Bool
    ) throws(IETF.RFC.`9113`.Error) -> IETF.RFC.`9110`.Field {
        guard !field.name.utf8.contains(where: { (0x41...0x5A).contains($0) }) else {
            throw .uppercase(name: field.name)
        }
        let name: IETF.RFC.`9110`.Field.Name
        do throws(IETF.RFC.`9110`.Field.Name.Error) {
            name = try IETF.RFC.`9110`.Field.Name(field.name)
        } catch {
            throw .name(field.name, error)
        }
        guard isValid(field.value) else { throw .value(field.value, name: field.name) }
        switch field.name {
        case "connection", "proxy-connection", "keep-alive", "transfer-encoding", "upgrade":
            throw .connection(name: field.name)

        case "te":
            guard inRequest, field.value.lowercased() == "trailers" else { throw .te(field.value) }

        default:
            break
        }
        return IETF.RFC.`9110`.Field(name: name, value: IETF.RFC.`9110`.Field.Value(unchecked: field.value))
    }

    private static func isValid(_ value: String) -> Bool {
        let bytes = value.utf8
        return !bytes.contains { $0 == 0x00 || $0 == 0x0A || $0 == 0x0D }
            && !isBlank(bytes.first)
            && !isBlank(bytes.last)
    }

    private static func isBlank(_ byte: UInt8?) -> Bool {
        byte == 0x20 || byte == 0x09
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
