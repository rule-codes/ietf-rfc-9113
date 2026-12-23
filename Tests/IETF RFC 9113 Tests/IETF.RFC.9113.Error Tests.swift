import IETF_RFC_3986
import IETF_RFC_9110
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Error Tests` {

    @Test(
        arguments: [
            .undefined(pseudo: ":x"), .misplaced(.status), .late(.path), .repeated(.path), .missing(.path),
            .invalid(.path, value: ""), .uppercase(name: "Accept"), .name("", .empty), .value("\n", name: "a"),
            .connection(name: "upgrade"), .te("gzip"), .contentLength(["1", "2"]), .host("a"),
        ] as [HTTP2.Error]
    )
    func `a fault that section 8 forbids makes the message malformed`(error: HTTP2.Error) {
        #expect(error.isMalformed)
    }

    @Test(arguments: [.switchingProtocols, .target(.asterisk)] as [HTTP2.Error])
    func `a message HTTP2 has no form for is not malformed`(error: HTTP2.Error) {
        #expect(!error.isMalformed)
    }
}
