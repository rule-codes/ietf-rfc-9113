import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Error.Code Tests` {

    @Test(
        arguments: [
            (0x0, "NO_ERROR"), (0x1, "PROTOCOL_ERROR"), (0x2, "INTERNAL_ERROR"), (0x3, "FLOW_CONTROL_ERROR"),
            (0x4, "SETTINGS_TIMEOUT"), (0x5, "STREAM_CLOSED"), (0x6, "FRAME_SIZE_ERROR"), (0x7, "REFUSED_STREAM"),
            (0x8, "CANCEL"), (0x9, "COMPRESSION_ERROR"), (0xA, "CONNECT_ERROR"), (0xB, "ENHANCE_YOUR_CALM"),
            (0xC, "INADEQUATE_SECURITY"), (0xD, "HTTP_1_1_REQUIRED"),
        ] as [(UInt32, String)]
    )
    func `a defined code has the name section 7 gives it`(number: UInt32, name: String) {
        let code = HTTP2.Error.Code(rawValue: number)
        #expect(code.name == name)
        #expect(code.description == name)
        #expect(code.isDefined)
        #expect(code.meaning == code)
    }

    @Test
    func `all codes are the numbers 0 to 13 in order`() {
        #expect(HTTP2.Error.Code.allCases.map(\.rawValue) == Array(0...13))
    }

    @Test(arguments: [0xE, 0xFFFF_FFFF] as [UInt32])
    func `an unknown code keeps its number and means an internal error`(number: UInt32) {
        let code = HTTP2.Error.Code(rawValue: number)
        #expect(code.rawValue == number)
        #expect(!code.isDefined)
        #expect(code.name == nil)
        #expect(code.meaning == .internal)
    }

    @Test
    func `an unknown code is written as its number`() {
        #expect(HTTP2.Error.Code(rawValue: 0xE).description == "0xe")
    }
}
