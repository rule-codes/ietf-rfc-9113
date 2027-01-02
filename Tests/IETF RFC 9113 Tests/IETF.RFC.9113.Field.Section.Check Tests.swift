import IETF_RFC_9110
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Field.Section.Check Tests` {

    private static let get = [(":method", "GET"), (":scheme", "https"), (":path", "/")]

    private static let connect = [(":method", "CONNECT"), (":authority", "a:1")]

    private func fault(_ kind: HTTP2.Field.Section.Kind, _ fields: [(String, String)]) -> HTTP2.Error? {
        var check = HTTP2.Field.Section.Check(kind)
        do throws(HTTP2.Error) {
            for field in fields { _ = try check.read(name: field.0, value: field.1) }
            try check.finish()
            return nil
        } catch {
            return error
        }
    }

    @Test
    func `a field is told apart as it is read`() throws {
        var check = HTTP2.Field.Section.Check(.response)
        #expect(try check.read(name: ":status", value: "200") == .status)
        #expect(try check.read(name: "x", value: "") == nil)
        try check.finish()
    }

    @Test
    func `a whole section of each kind is accepted`() {
        #expect(fault(.request, Self.get + [("te", "Trailers"), ("x", "a b")]) == nil)
        #expect(fault(.request, Self.connect) == nil)
        #expect(fault(.request, Self.connect + [(":protocol", "websocket"), (":scheme", "https"), (":path", "/")]) == nil)
        #expect(fault(.response, [(":status", "200")]) == nil)
        #expect(fault(.trailers, []) == nil)
    }

    @Test
    func `what is required is asked for at the end`() {
        #expect(fault(.request, []) == .missing(.method))
        #expect(fault(.request, [(":method", "GET")]) == .missing(.scheme))
        #expect(fault(.request, [(":method", "GET"), (":scheme", "https")]) == .missing(.path))
        #expect(fault(.request, [(":method", "CONNECT")]) == .missing(.authority))
        #expect(fault(.request, Self.connect + [(":protocol", "websocket")]) == .missing(.scheme))
        #expect(fault(.response, [("x", "a")]) == .missing(.status))
    }

    @Test
    func `a CONNECT has neither scheme nor path, and only a CONNECT has a protocol`() {
        #expect(fault(.request, Self.connect + [(":scheme", "https")]) == .misplaced(.scheme))
        #expect(fault(.request, Self.connect + [(":path", "/")]) == .misplaced(.path))
        #expect(fault(.request, Self.get + [(":protocol", "websocket")]) == .misplaced(.protocol))
    }

    @Test(arguments: HTTP2.Field.Section.Kind.allCases, HTTP2.Field.Pseudo.allCases)
    func `a kind admits its own pseudo-header fields`(kind: HTTP2.Field.Section.Kind, pseudo: HTTP2.Field.Pseudo) {
        let refusal = fault(kind, [(pseudo.name, pseudo == .status ? "200" : "a")])
        #expect(kind.admits(pseudo) == (refusal != .misplaced(pseudo)))
    }

    @Test(arguments: ["http", "https", "HTTPS"])
    func `a path of http is not empty, wherever the scheme stands`(scheme: String) {
        #expect(fault(.request, [(":path", ""), (":method", "GET"), (":scheme", scheme)]) == .invalid(.path, value: ""))
        #expect(fault(.request, [(":path", ""), (":method", "GET"), (":scheme", "coap")]) == nil)
    }

    @Test(arguments: ["a b", "a\tb", "a\u{1}b", "a\u{7F}", "a\0", " a"])
    func `a pseudo-header field holds no blank and no control character`(value: String) {
        #expect(fault(.request, [(":authority", value)]) == .invalid(.authority, value: value))
        #expect(fault(.request, [(":path", value)]) == .invalid(.path, value: value))
    }

    @Test
    func `the syntax of a method, an authority and a path is not judged`() {
        #expect(fault(.request, [(":method", "("), (":scheme", "1"), (":authority", "a@:b"), (":path", "caf\u{E9}")]) == nil)
    }

    @Test(arguments: ["", "20", "2000", "099", "2x0", "1xx"])
    func `a status is three digits`(value: String) {
        #expect(fault(.response, [(":status", value)]) == .invalid(.status, value: value))
    }

    @Test
    func `TE stands in a request alone`() {
        #expect(fault(.request, Self.get + [("te", "gzip")]) == .te("gzip"))
        #expect(fault(.response, [(":status", "200"), ("te", "trailers")]) == .te("trailers"))
        #expect(fault(.trailers, [("te", "trailers")]) == .te("trailers"))
    }

    @Test
    func `order, repetition and names are judged at the field`() {
        #expect(fault(.request, [("x", "a"), (":method", "GET")]) == .late(.method))
        #expect(fault(.response, [("x", "a"), (":path", "/")]) == .late(.path))
        #expect(fault(.request, [(":path", "/"), (":path", "/")]) == .repeated(.path))
        #expect(fault(.request, [(":other", "a")]) == .undefined(pseudo: ":other"))
        #expect(fault(.trailers, [("", "a")]) == .name("", .empty))
        #expect(fault(.trailers, [("X", "a")]) == .uppercase(name: "X"))
        #expect(fault(.trailers, [("x", "a ")]) == .value("a ", name: "x"))
        #expect(fault(.trailers, [("upgrade", "a")]) == .connection(name: "upgrade"))
    }
}
