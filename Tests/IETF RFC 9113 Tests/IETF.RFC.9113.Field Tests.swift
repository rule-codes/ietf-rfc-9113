import Byte
import IETF_RFC_7541
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Field Tests` {

    @Test
    func `a field is written as its name and value`() {
        #expect(HTTP2.Field(name: ":status", value: "200").description == ":status: 200")
    }

    @Test
    func `a field goes to its compressed form and back`() {
        let field = HTTP2.Field(name: "content-type", value: "text/plain")
        let compressed = IETF.RFC.`7541`.Field(field)
        #expect(compressed == .init(name: [Byte](utf8: "content-type"), value: [Byte](utf8: "text/plain")))
        #expect(HTTP2.Field(compressed) == field)
    }

    @Test(arguments: ["authorization", "proxy-authorization", "set-cookie"])
    func `a field that holds a secret is never put in a table`(name: String) {
        #expect(IETF.RFC.`7541`.Field(HTTP2.Field(name: name, value: "secret")).indexing == .never)
    }
}
