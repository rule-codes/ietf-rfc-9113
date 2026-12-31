import Cardinal
import IETF_RFC_9110
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Message Tests` {

    private typealias Message = HTTP2.Message

    @Test
    func `a response has informational heads, one final head, content and trailers`() throws {
        var message = Message(.response(to: .get))
        try message.head(103)
        try message.head(100)
        #expect(message.stage == .head)
        #expect(throws: Message.Error.early) { try message.data(1) }
        #expect(throws: Message.Error.early) { try message.trailers(end: .ended) }
        try message.head(200)
        #expect(message.stage == .content)
        #expect(throws: Message.Error.late) { try message.head(200) }
        try message.data(3)
        #expect(throws: Message.Error.trailers) { try message.trailers(end: .open) }
        try message.trailers(end: .ended)
        #expect(message.stage == .ended)
        #expect(throws: Message.Error.late) { try message.data(0) }
        #expect(throws: Message.Error.late) { try message.trailers(end: .ended) }
    }

    @Test
    func `an informational response neither ends a stream nor switches protocols`() throws {
        var message = Message(.response(to: .get))
        #expect(throws: Message.Error.informational(103)) { try message.head(103, end: .ended) }
        #expect(throws: Message.Error.informational(101)) { try message.head(101) }
    }

    @Test
    func `a response has a status and a request has none`() throws {
        var response = Message(.response(to: .get))
        #expect(throws: Message.Error.status) { try response.head() }
        var request = Message(.request(.get))
        #expect(throws: Message.Error.status) { try request.head(200) }
        try request.head(end: .ended)
        #expect(request.stage == .ended)
    }

    @Test
    func `the content has the length its head states`() throws {
        var request = Message(.request(.post))
        try request.head(length: .init(5))
        try request.data(3)
        var long = request
        #expect(throws: Message.Error.length) { try long.data(3) }
        var short = request
        #expect(throws: Message.Error.length) { try short.data(1, end: .ended) }
        var trailed = request
        #expect(throws: Message.Error.length) { try trailed.trailers(end: .ended) }
        try request.data(2)
        try request.data(0, end: .ended)
        #expect(request.stage == .ended)
        var none = Message(.request(.post))
        #expect(throws: Message.Error.length) { try none.head(length: .init(1), end: .ended) }
    }

    @Test(arguments: [(IETF.RFC.`9110`.Method.head, 200), (.get, 204), (.get, 304)])
    func `a response without content may state a length`(method: IETF.RFC.`9110`.Method, code: Int) throws {
        var message = Message(.response(to: method))
        try message.head(.init(code), length: .init(9))
        #expect(throws: Message.Error.content) { try message.data(1) }
        try message.data(0, end: .ended)
        #expect(message.stage == .ended)
    }

    @Test
    func `a tunnel of CONNECT has neither a length nor trailers`() throws {
        var request = Message(.request(.connect))
        try request.head()
        var response = Message(.response(to: .connect))
        try response.head(200, length: .init(1))
        #expect(request.stage == .tunnel && response.stage == .tunnel)
        try response.data(100)
        #expect(throws: Message.Error.trailers) { try response.trailers(end: .ended) }
        try response.data(0, end: .ended)
        var refused = Message(.response(to: .connect))
        try refused.head(403)
        #expect(refused.stage == .content)
    }

    @Test
    func `a malformed message is a protocol error of its stream`() {
        #expect(HTTP2.Frame.Error(.length, on: 3) == .refusing(3, .protocol, .message(.length)))
    }
}
