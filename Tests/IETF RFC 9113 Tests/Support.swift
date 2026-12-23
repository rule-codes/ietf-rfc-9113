import IETF_RFC_9110
import IETF_RFC_9113

typealias HTTP = IETF.RFC.`9110`
typealias HTTP2 = IETF.RFC.`9113`

extension HTTP2.Field.Section {
    init(_ fields: [(String, String)]) {
        self.init(fields.map { HTTP2.Field(name: $0.0, value: $0.1) })
    }
}
