public import IETF_RFC

extension IETF.RFC.`9113` {

    @frozen public struct Field: Hashable, Sendable {

        public let name: String

        public let value: String

        public init(name: String, value: String) {
            self.name = name
            self.value = value
        }
    }
}

extension IETF.RFC.`9113`.Field {

    init(_ pseudo: Pseudo, _ value: some CustomStringConvertible) {
        self.init(name: pseudo.name, value: value.description)
    }
}

extension IETF.RFC.`9113`.Field: CustomStringConvertible {

    public var description: String {
        "\(name): \(value)"
    }
}
