import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Field.Pseudo Tests` {

    @Test
    func `the names are those of section 8.3 and RFC 8441`() {
        #expect(
            HTTP2.Field.Pseudo.allCases.map(\.name)
                == [":method", ":scheme", ":authority", ":path", ":protocol", ":status"]
        )
    }

    @Test(arguments: HTTP2.Field.Pseudo.allCases)
    func `a name reads back`(pseudo: HTTP2.Field.Pseudo) {
        #expect(HTTP2.Field.Pseudo(name: pseudo.name) == pseudo)
    }

    @Test(arguments: ["method", ":Method", ":", ""])
    func `another name is no pseudo-header field`(name: String) {
        #expect(HTTP2.Field.Pseudo(name: name) == nil)
    }
}
