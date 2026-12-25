import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Settings Tests` {

    @Test
    func `the initial values are those of section 6`() {
        let settings = HTTP2.Settings()
        #expect(settings.headerTableSize == 4_096)
        #expect(settings.push == .enabled)
        #expect(settings.maximumConcurrentStreams == nil)
        #expect(settings.initialWindowSize == 65_535)
        #expect(settings.maximumFrameSize == .initial)
        #expect(settings.maximumHeaderListSize == nil)
    }

    @Test
    func `values apply in order and an unknown one is ignored`() throws {
        var settings = HTTP2.Settings()
        try settings.apply([
            .init(identifier: .headerTableSize, value: 1),
            .init(identifier: .headerTableSize, value: 2),
            .init(identifier: .init(rawValue: 0x99), value: 3),
            .init(identifier: .enablePush, value: 0),
        ])
        #expect(settings.headerTableSize == 2)
        #expect(settings.push == .disabled)
    }

    @Test
    func `a refused value leaves the settings as they were`() {
        var settings = HTTP2.Settings()
        let error = #expect(throws: HTTP2.Frame.Error.self) {
            try settings.apply([
                .init(identifier: .headerTableSize, value: 1),
                .init(identifier: .maximumFrameSize, value: 1),
            ])
        }
        #expect(error?.code == .protocol)
        #expect(settings == HTTP2.Settings())
    }
}
