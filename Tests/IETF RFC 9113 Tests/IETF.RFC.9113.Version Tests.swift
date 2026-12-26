import IETF_RFC_9110
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Version Tests` {

    @Test
    func `the version of HTTP/2 is 2.0`() throws {
        #expect(HTTP2.Version.value == (try HTTP.Version(major: 2, minor: 0)))
    }
}
