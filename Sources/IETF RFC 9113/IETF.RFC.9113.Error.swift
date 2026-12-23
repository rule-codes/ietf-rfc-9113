public import IETF_RFC_9110

extension IETF.RFC.`9113` {

    @frozen public enum Error: Swift::Error, Hashable {

        case undefined(pseudo: String)

        case misplaced(Field.Pseudo)

        case late(Field.Pseudo)

        case repeated(Field.Pseudo)

        case missing(Field.Pseudo)

        case invalid(Field.Pseudo, value: String)

        case uppercase(name: String)

        case name(String, IETF.RFC.`9110`.Field.Name.Error)

        case value(String, name: String)

        case connection(name: String)

        case te(String)

        case contentLength([String])

        case host(String)

        case switchingProtocols

        case target(IETF.RFC.`9110`.Target)
    }
}

extension IETF.RFC.`9113`.Error {

    public var isMalformed: Bool {
        switch self {
        case .undefined, .misplaced, .late, .repeated, .missing, .invalid, .uppercase, .name, .value,
            .connection, .te, .contentLength, .host:
            true

        case .switchingProtocols, .target:
            false
        }
    }
}
