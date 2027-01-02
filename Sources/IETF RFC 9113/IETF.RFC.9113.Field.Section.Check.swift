public import IETF_RFC
import IETF_RFC_9110

extension IETF.RFC.`9113`.Field.Section {

    public struct Check: Hashable {

        public let kind: Kind

        private var seen: IETF.RFC.`9113`.Field.Pseudo.Seen

        private var isPastPseudo: Bool

        private var isConnect: Bool

        private var isHTTP: Bool

        private var isPathEmpty: Bool

        public init(_ kind: Kind) {
            self.kind = kind
            self.seen = []
            self.isPastPseudo = false
            self.isConnect = false
            self.isHTTP = false
            self.isPathEmpty = false
        }
    }
}

extension IETF.RFC.`9113`.Field.Section.Check {

    public mutating func read(
        name: String,
        value: String
    ) throws(IETF.RFC.`9113`.Error) -> IETF.RFC.`9113`.Field.Pseudo? {
        guard name.utf8.first == UInt8(ascii: ":") else {
            isPastPseudo = true
            try regular(name, value)
            return nil
        }
        guard let pseudo = IETF.RFC.`9113`.Field.Pseudo(name: name) else { throw .undefined(pseudo: name) }
        try insert(pseudo, value)
        return pseudo
    }

    public func finish() throws(IETF.RFC.`9113`.Error) {
        switch kind {
        case .trailers: break
        case .response: try require(.status)
        case .request: try finishRequest()
        }
    }

    private func finishRequest() throws(IETF.RFC.`9113`.Error) {
        try require(.method)
        let isExtended = seen.contains(.init(.protocol))
        guard isConnect || !isExtended else { throw .misplaced(.protocol) }
        guard !isConnect || isExtended else {
            guard !seen.contains(.init(.scheme)) else { throw .misplaced(.scheme) }
            guard !seen.contains(.init(.path)) else { throw .misplaced(.path) }
            return try require(.authority)
        }
        try require(.scheme)
        try require(.path)
        guard !isHTTP || !isPathEmpty else { throw .invalid(.path, value: "") }
    }

    private func require(_ name: IETF.RFC.`9113`.Field.Pseudo) throws(IETF.RFC.`9113`.Error) {
        guard seen.contains(.init(name)) else { throw .missing(name) }
    }

    private mutating func insert(
        _ name: IETF.RFC.`9113`.Field.Pseudo,
        _ value: String
    ) throws(IETF.RFC.`9113`.Error) {
        guard !isPastPseudo else { throw .late(name) }
        guard !Self.contains(value, where: { $0 <= 0x20 || $0 == 0x7F }) else { throw .invalid(name, value: value) }
        guard seen.insert(.init(name)).inserted else { throw .repeated(name) }
        guard kind.admits(name) else { throw .misplaced(name) }
        switch name {
        case .method: isConnect = value == "CONNECT"
        case .scheme: isHTTP = Self.isEqual(value, to: "http") || Self.isEqual(value, to: "https")
        case .path: isPathEmpty = value.isEmpty
        case .status: _ = try IETF.RFC.`9110`.Status(pseudo: value)
        case .authority, .protocol: break
        }
    }

    private func regular(_ name: String, _ value: String) throws(IETF.RFC.`9113`.Error) {
        guard !Self.contains(name, where: { (0x41...0x5A).contains($0) }) else { throw .uppercase(name: name) }
        do throws(IETF.RFC.`9110`.Field.Name.Error) {
            _ = try IETF.RFC.`9110`.Field.Name(name)
        } catch {
            throw .name(name, error)
        }
        switch name {
        case "connection", "proxy-connection", "keep-alive", "transfer-encoding", "upgrade":
            throw .connection(name: name)

        default:
            guard Self.isValid(value) else { throw .value(value, name: name) }
        }
        guard name != "te" || (kind == .request && Self.isEqual(value, to: "trailers")) else { throw .te(value) }
    }

    private static func isValid(_ value: String) -> Bool {
        let bytes = value.utf8
        return !contains(value, where: { $0 == 0x00 || $0 == 0x0A || $0 == 0x0D })
            && !isBlank(bytes.first)
            && !isBlank(bytes.last)
    }

    private static func contains(_ text: String, where isMatch: (UInt8) -> Bool) -> Bool {
        let octets = text.utf8Span.span
        for index in octets.indices where isMatch(octets[index]) {
            return true
        }
        return false
    }

    private static func isBlank(_ byte: UInt8?) -> Bool {
        byte == 0x20 || byte == 0x09
    }

    private static func isEqual(_ text: String, to lowercase: String) -> Bool {
        text.utf8.elementsEqual(lowercase.utf8) { ((0x41...0x5A).contains($0) ? $0 + 0x20 : $0) == $1 }
    }
}
