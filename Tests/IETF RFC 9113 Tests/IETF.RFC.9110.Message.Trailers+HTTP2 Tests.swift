import IETF_RFC_3986
import IETF_RFC_9110
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9110.Message.Trailers+HTTP2 Tests` {

    @Test
    func `the trailers of section 8.8.5 go to RFC 9110 and back`() throws {
        let section = HTTP2.Field.Section([("foo", "bar")])
        let trailers = try HTTP.Message.Trailers(section)
        #expect(trailers.map(\.description) == ["foo: bar"])
        #expect(try HTTP2.Field.Section(trailers) == section)
    }

    @Test(arguments: HTTP2.Field.Pseudo.allCases)
    func `trailers hold no pseudo-header field`(pseudo: HTTP2.Field.Pseudo) {
        #expect(throws: HTTP2.Error.misplaced(pseudo)) {
            try HTTP.Message.Trailers(HTTP2.Field.Section([(pseudo.name, "200")]))
        }
    }

    @Test
    func `trailers hold no field of one connection`() {
        #expect(throws: HTTP2.Error.connection(name: "upgrade")) {
            try HTTP.Message.Trailers(HTTP2.Field.Section([("upgrade", "a")]))
        }
    }
}
