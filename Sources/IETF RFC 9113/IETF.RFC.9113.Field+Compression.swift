import Byte
public import IETF_RFC
public import IETF_RFC_7541

extension IETF.RFC.`9113`.Field {

    public init(_ field: IETF.RFC.`7541`.Field) {
        self.init(
            name: String(decoding: field.name, as: UTF8.self),
            value: String(decoding: field.value, as: UTF8.self)
        )
    }
}

extension IETF.RFC.`7541`.Field {

    public init(_ field: IETF.RFC.`9113`.Field) {
        let indexing: Indexing =
            switch field.name {
            case "authorization", "proxy-authorization", "set-cookie": .never
            default: .incremental
            }
        self.init(name: [Byte](utf8: field.name), value: [Byte](utf8: field.value), indexing: indexing)
    }
}
