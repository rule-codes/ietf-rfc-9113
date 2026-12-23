import IETF_RFC_3986
import IETF_RFC_9110
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Request.Path Tests` {

    @Test(arguments: ["/", "/a/b", "/a?", "/a?b=c", "/a?b?c", "//a", "/a%20b", "*", ""])
    func `a path reads back as it was written`(text: String) throws {
        #expect(try HTTP2.Request.Path(text).description == text)
    }

    @Test(arguments: [
        "/a b", "/a#b", "/a?b#c", "/%zz", "/a?%zz", "/\u{E9}", "/a\tb", "/a\u{7F}", "a", "https://example.org/",
    ])
    func `a path that is no path is refused`(text: String) {
        #expect(throws: HTTP2.Error.invalid(.path, value: text)) { try HTTP2.Request.Path(text) }
    }
}
