import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Frame.Kind Tests` {

    @Test
    func `the frame types are those of section 6, numbered from zero`() {
        #expect(HTTP2.Frame.Kind.allCases.map(\.rawValue) == Array(0...9))
        #expect(
            HTTP2.Frame.Kind.allCases.map(\.name) == [
                "DATA", "HEADERS", "PRIORITY", "RST_STREAM", "SETTINGS",
                "PUSH_PROMISE", "PING", "GOAWAY", "WINDOW_UPDATE", "CONTINUATION",
            ]
        )
        #expect(HTTP2.Frame.Kind(rawValue: 0x20).name == nil)
    }
}
