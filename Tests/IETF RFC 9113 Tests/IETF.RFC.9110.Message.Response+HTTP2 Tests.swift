import IETF_RFC_3986
import IETF_RFC_9110
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9110.Message.Response+HTTP2 Tests` {

    private typealias Response = HTTP.Message.Response<Never>

    @Test(
        arguments: [
            [(":status", "304"), ("etag", "\"xyzzy\""), ("expires", "Thu, 23 Jan 2020 10:00:00 GMT")],
            [(":status", "200"), ("content-type", "image/jpeg"), ("content-length", "123")],
            [(":status", "100"), ("extension-field", "bar")],
            [(":status", "200"), ("content-type", "image/jpeg"), ("trailer", "Foo")],
        ] as [[(String, String)]]
    )
    func `the responses of section 8.8 go to RFC 9110 and back`(fields: [(String, String)]) throws {
        let section = HTTP2.Field.Section(fields)
        #expect(try HTTP2.Field.Section(Response(section)) == section)
    }

    @Test
    func `an interim response is one with an informational status`() throws {
        let response = try Response(HTTP2.Field.Section([(":status", "103"), ("link", "</a.css>")]))
        #expect(response.status.isInformational)
        #expect(response.headers.map(\.description) == ["link: </a.css>"])
    }

    @Test
    func `a response without a status is refused`() {
        #expect(throws: HTTP2.Error.missing(.status)) { try Response(HTTP2.Field.Section([("a", "b")])) }
    }

    @Test(arguments: ["", "20", "2000", "099", "2x0", "+20"])
    func `a status that is not three digits is refused`(text: String) {
        #expect(throws: HTTP2.Error.invalid(.status, value: text)) {
            try Response(HTTP2.Field.Section([(":status", text)]))
        }
    }

    @Test(arguments: [":method", ":scheme", ":authority", ":path", ":protocol"])
    func `a pseudo-header field of a request is refused`(name: String) throws {
        let pseudo = try #require(HTTP2.Field.Pseudo(name: name))
        #expect(throws: HTTP2.Error.misplaced(pseudo)) {
            try Response(HTTP2.Field.Section([(":status", "200"), (name, "a")]))
        }
    }

    @Test
    func `a second status and one after another field are refused`() {
        #expect(throws: HTTP2.Error.repeated(.status)) {
            try Response(HTTP2.Field.Section([(":status", "200"), (":status", "200")]))
        }
        #expect(throws: HTTP2.Error.late(.status)) {
            try Response(HTTP2.Field.Section([("a", "b"), (":status", "200")]))
        }
    }

    @Test
    func `HTTP2 has no switching of protocols, in or out`() {
        #expect(throws: HTTP2.Error.switchingProtocols) {
            try Response(HTTP2.Field.Section([(":status", "101")]))
        }
        #expect(throws: HTTP2.Error.switchingProtocols) {
            try HTTP2.Field.Section(Response(status: .switchingProtocols))
        }
    }

    @Test
    func `names are written in lower case`() throws {
        let response = Response(status: .ok, headers: [try HTTP.Field(name: "Content-Type", value: "text/plain")])
        #expect(
            try HTTP2.Field.Section(response)
                == HTTP2.Field.Section([(":status", "200"), ("content-type", "text/plain")])
        )
    }
}
