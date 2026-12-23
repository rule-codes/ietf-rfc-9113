import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Field Tests` {

    @Test
    func `a field is written as its name and value`() {
        #expect(HTTP2.Field(name: ":status", value: "200").description == ":status: 200")
    }
}
