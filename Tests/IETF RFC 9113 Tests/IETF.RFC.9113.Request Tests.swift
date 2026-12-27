import IETF_RFC_3986
import IETF_RFC_9110
import IETF_RFC_9113
import Testing

@Suite
struct `IETF.RFC.9113.Request Tests` {

    private static let head = [
        HTTP2.Field(name: ":method", value: "GET"),
        HTTP2.Field(name: ":scheme", value: "https"),
        HTTP2.Field(name: ":authority", value: "example.org"),
        HTTP2.Field(name: ":path", value: "/resource"),
    ]

    private func headers(_ fields: [(String, String)]) throws(HTTP2.Error) -> [String] {
        let rest = fields.map { HTTP2.Field(name: $0.0, value: $0.1) }
        return try HTTP2.Request(HTTP2.Field.Section(Self.head + rest)).headers.map(\.description)
    }

    private func fault(_ fields: [(String, String)]) -> HTTP2.Error? {
        do throws(HTTP2.Error) {
            _ = try HTTP2.Request(HTTP2.Field.Section(fields))
            return nil
        } catch {
            return error
        }
    }

    private func fault(adding fields: [(String, String)]) -> HTTP2.Error? {
        do throws(HTTP2.Error) {
            _ = try headers(fields)
            return nil
        } catch {
            return error
        }
    }

    @Test
    func `the simple request of section 8.8.1`() throws {
        let section = HTTP2.Field.Section([
            (":method", "GET"), (":scheme", "https"), (":authority", "example.org"), (":path", "/resource"),
            ("host", "example.org"), ("accept", "image/jpeg"),
        ])
        let request = try HTTP2.Request(section)
        let message = HTTP.Message.Request<Never>(request)
        #expect(message.method == .get)
        #expect(message.target == .resource(try IETF.RFC.`3986`.URI("https://example.org/resource")))
        #expect(message.headers[.accept].map(\.text) == ["image/jpeg"])
        #expect(try HTTP2.Field.Section(request) == section)
    }

    @Test
    func `the complex request of section 8.8.3`() throws {
        let section = HTTP2.Field.Section([
            (":method", "POST"), (":scheme", "https"), (":authority", "example.org"), (":path", "/resource"),
            ("content-type", "image/jpeg"), ("host", "example.org"), ("content-length", "123"),
        ])
        let request = try HTTP2.Request(section)
        #expect(request.control.method == .post)
        #expect(request.headers[.contentLength].map(\.text) == ["123"])
        #expect(try HTTP2.Field.Section(request) == section)
    }

    @Test
    func `the extended CONNECT of RFC 8441 section 5.1`() throws {
        let section = HTTP2.Field.Section([
            (":method", "CONNECT"), (":protocol", "websocket"), (":scheme", "https"),
            (":authority", "server.example.com"), (":path", "/chat"),
            ("sec-websocket-protocol", "chat, superchat"), ("sec-websocket-version", "13"),
            ("origin", "http://www.example.com"),
        ])
        let request = try HTTP2.Request(section)
        #expect(request.control.protocol?.description == "websocket")
        #expect(request.control.method == .connect)
        #expect(request.control.path?.description == "/chat")
        #expect(try HTTP2.Field.Section(request) == section)
        let message = HTTP.Message.Request<Never>(request)
        #expect(try HTTP2.Request(message, scheme: .https, protocol: HTTP.Token("websocket")) == request)
    }

    @Test(
        arguments: [
            [(":method", "GET"), (":scheme", "https"), (":authority", "example.org:8443"), (":path", "/a?b=c"), ("x", "1")],
            [(":method", "GET"), (":scheme", "https"), (":authority", "[2001:db8::1]:8443"), (":path", "/")],
            [(":method", "GET"), (":scheme", "https"), (":path", "/a")],
            [(":method", "GET"), (":scheme", "https"), (":authority", "example.org"), (":path", "//a")],
            [(":method", "OPTIONS"), (":scheme", "https"), (":authority", "example.org"), (":path", "*")],
            [(":method", "CONNECT"), (":authority", "example.org:443")],
        ] as [[(String, String)]]
    )
    func `a request goes to RFC 9110 and back`(fields: [(String, String)]) throws {
        let section = HTTP2.Field.Section(fields)
        let message = HTTP.Message.Request<Never>(try HTTP2.Request(section))
        #expect(try HTTP2.Field.Section(HTTP2.Request(message, scheme: .https)) == section)
    }

    @Test
    func `a request that names its authority in Host alone has it in its target`() throws {
        let request = try HTTP2.Request(
            HTTP2.Field.Section([(":method", "GET"), (":scheme", "https"), (":path", "/a"), ("host", "example.org")])
        )
        let message = HTTP.Message.Request<Never>(request)
        #expect(message.target == .resource(try IETF.RFC.`3986`.URI("https://example.org/a")))
        #expect(message.headers[.host].map(\.text) == ["example.org"])
    }

    @Test
    func `TE stands in a request header section alone`() {
        let response = HTTP2.Field.Section([(":status", "200"), ("te", "trailers")])
        #expect(throws: HTTP2.Error.te("trailers")) { try HTTP.Message.Response<Never>(response) }
        let trailers = HTTP2.Field.Section([("te", "trailers")])
        #expect(throws: HTTP2.Error.te("trailers")) { try HTTP.Message.Trailers(trailers) }
    }

    @Test
    func `the asterisk form keeps its authority in Host`() throws {
        let request = try HTTP2.Request(
            HTTP2.Field.Section([
                (":method", "OPTIONS"), (":scheme", "https"), (":authority", "example.org"), (":path", "*"),
            ])
        )
        let message = HTTP.Message.Request<Never>(request)
        #expect(message.target == .asterisk)
        #expect(message.headers[.host].map(\.text) == ["example.org"])
    }

    @Test
    func `the order of the pseudo-header fields does not matter and that of the others is kept`() throws {
        let request = try HTTP2.Request(
            HTTP2.Field.Section([
                (":path", "/resource"), (":authority", "example.org"), (":method", "GET"), (":scheme", "https"),
                ("b", "1"), ("a", "2"), ("b", "3"),
            ])
        )
        #expect(request.control == (try HTTP2.Request(HTTP2.Field.Section(Self.head)).control))
        #expect(request.headers.map(\.description) == ["b: 1", "a: 2", "b: 3"])
    }

    @Test
    func `a pseudo-header field after another field is refused`() {
        #expect(
            fault([(":method", "GET"), (":scheme", "https"), ("accept", "*/*"), (":path", "/")]) == .late(.path)
        )
    }

    @Test
    func `a pseudo-header field that comes twice is refused, also with the same value`() {
        #expect(fault(adding: [(":path", "/resource")]) == .repeated(.path))
    }

    @Test
    func `a pseudo-header field without a definition is refused`() {
        #expect(fault(adding: [(":version", "2")]) == .undefined(pseudo: ":version"))
    }

    @Test
    func `a pseudo-header field of a response is refused`() {
        #expect(fault(adding: [(":status", "200")]) == .misplaced(.status))
    }

    @Test
    func `a request without its method, scheme or path is refused`() {
        #expect(fault([(":scheme", "https"), (":path", "/")]) == .missing(.method))
        #expect(fault([(":method", "GET"), (":path", "/")]) == .missing(.scheme))
        #expect(fault([(":method", "GET"), (":scheme", "https")]) == .missing(.path))
    }

    @Test
    func `an invalid method, scheme or authority is refused`() {
        #expect(fault([(":method", "G T"), (":scheme", "https"), (":path", "/")]) == .invalid(.method, value: "G T"))
        #expect(fault([(":method", "GET"), (":scheme", "1"), (":path", "/")]) == .invalid(.scheme, value: "1"))
        #expect(
            fault([(":method", "GET"), (":scheme", "https"), (":authority", ""), (":path", "/")])
                == .invalid(.authority, value: "")
        )
    }

    @Test
    func `an authority with userinfo is refused over https`() {
        #expect(
            fault([(":method", "GET"), (":scheme", "https"), (":authority", "me@example.org"), (":path", "/")])
                == .invalid(.authority, value: "me@example.org")
        )
    }

    @Test(arguments: ["", "a", "*"])
    func `a path of https is absolute`(path: String) {
        #expect(fault([(":method", "GET"), (":scheme", "https"), (":path", path)]) == .invalid(.path, value: path))
    }

    @Test
    func `another scheme may have an empty path`() {
        #expect(fault([(":method", "GET"), (":scheme", "example"), (":path", "")]) == nil)
    }

    @Test
    func `CONNECT has an authority with a port and neither scheme nor path`() {
        #expect(fault([(":method", "CONNECT")]) == .missing(.authority))
        #expect(
            fault([(":method", "CONNECT"), (":authority", "example.org")]) == .invalid(.authority, value: "example.org")
        )
        #expect(
            fault([(":method", "CONNECT"), (":scheme", "https"), (":authority", "example.org:443")]) == .misplaced(.scheme)
        )
        #expect(fault([(":method", "CONNECT"), (":authority", "example.org:443"), (":path", "/")]) == .misplaced(.path))
    }

    @Test
    func `a protocol goes with CONNECT alone, and then with a scheme and a path`() {
        #expect(
            fault([(":method", "GET"), (":protocol", "websocket"), (":scheme", "https"), (":path", "/")])
                == .misplaced(.protocol)
        )
        #expect(fault([(":method", "CONNECT"), (":protocol", "websocket"), (":path", "/")]) == .missing(.scheme))
        #expect(fault([(":method", "CONNECT"), (":protocol", "websocket"), (":scheme", "https")]) == .missing(.path))
        #expect(
            fault([(":method", "CONNECT"), (":protocol", "a b"), (":scheme", "https"), (":path", "/")])
                == .invalid(.protocol, value: "a b")
        )
    }

    @Test
    func `a name with an uppercase letter is refused`() {
        #expect(fault(adding: [("Accept", "*/*")]) == .uppercase(name: "Accept"))
    }

    @Test
    func `a name that is no token is refused`() {
        #expect(fault(adding: [("", "a")]) == .name("", .empty))
        #expect(fault(adding: [("a b", "a")]) == .name("a b", .invalidCharacter(0x20)))
        #expect(fault(adding: [("a:b", "a")]) == .name("a:b", .invalidCharacter(0x3A)))
        #expect(fault(adding: [("a\u{7F}", "a")]) == .name("a\u{7F}", .invalidCharacter(0x7F)))
    }

    @Test(arguments: ["a\0b", "a\nb", "a\rb", "a\r\nb", " a", "a ", "\ta", "a\t", " "])
    func `a value with NUL, LF or CR, or with a blank at an end, is refused`(value: String) {
        #expect(fault(adding: [("x", value)]) == .value(value, name: "x"))
    }

    @Test
    func `an empty value and blanks inside a value are kept`() throws {
        #expect(try headers([("x", ""), ("y", "a \t b")]) == ["x: ", "y: a \t b"])
    }

    @Test(arguments: ["connection", "proxy-connection", "keep-alive", "transfer-encoding", "upgrade"])
    func `a field of one connection is refused`(name: String) {
        #expect(fault(adding: [(name, "a")]) == .connection(name: name))
    }

    @Test
    func `TE holds nothing but trailers`() throws {
        #expect(try headers([("te", "trailers")]) == ["te: trailers"])
        #expect(fault(adding: [("te", "trailers, gzip")]) == .te("trailers, gzip"))
    }

    @Test
    func `Cookie lines become one, where the first stood`() throws {
        #expect(
            try headers([("cookie", "a=b"), ("accept", "*/*"), ("cookie", "c=d"), ("cookie", "e=f")])
                == ["cookie: a=b; c=d; e=f", "accept: */*"]
        )
    }

    @Test
    func `lengths that agree become one`() throws {
        #expect(try headers([("content-length", "42"), ("x", "1"), ("content-length", "42")]) == ["content-length: 42", "x: 1"])
        #expect(try headers([("content-length", "42, 42")]) == ["content-length: 42"])
    }

    @Test
    func `lengths that do not agree are refused`() {
        #expect(fault(adding: [("content-length", "42"), ("content-length", "43")]) == .contentLength(["42", "43"]))
        #expect(fault(adding: [("content-length", "42, 43")]) == .contentLength(["42, 43"]))
    }

    @Test(arguments: ["", "-1", "+1", "a", "1,", "0x1"])
    func `a length that is no number is refused`(value: String) {
        #expect(fault(adding: [("content-length", value)]) == .contentLength([value]))
    }

    @Test
    func `a Host that names the authority is kept and another one is refused`() throws {
        #expect(try headers([("host", "EXAMPLE.org:443")]) == ["host: EXAMPLE.org:443"])
        #expect(fault(adding: [("host", "example.com")]) == .host("example.com"))
        #expect(fault(adding: [("host", "example.org:80")]) == .host("example.org:80"))
    }

    @Test
    func `an origin target takes its authority from Host and its scheme from the caller`() throws {
        let message = HTTP.Message.Request<Never>(
            method: .get,
            target: try HTTP.Target("/a?b"),
            headers: [try HTTP.Field(name: "Host", value: "example.org"), try HTTP.Field(name: "X-Y", value: "1")]
        )
        #expect(
            try HTTP2.Field.Section(HTTP2.Request(message, scheme: .http))
                == HTTP2.Field.Section([
                    (":method", "GET"), (":scheme", "http"), (":authority", "example.org"), (":path", "/a?b"), ("x-y", "1"),
                ])
        )
    }

    @Test
    func `a URI without a path asks for the root, and with OPTIONS for the server`() throws {
        let target = HTTP.Target.resource(try IETF.RFC.`3986`.URI("https://example.org"))
        let get = HTTP.Message.Request<Never>(method: .get, target: target)
        let options = HTTP.Message.Request<Never>(method: .options, target: target)
        #expect(try HTTP2.Request(get, scheme: .https).control.path?.description == "/")
        #expect(try HTTP2.Request(options, scheme: .https).control.path == .asterisk)
    }

    @Test
    func `a target that does not fit its method is refused, and the message is not malformed`() throws {
        let message = HTTP.Message.Request<Never>(method: .connect, target: .asterisk)
        #expect(throws: HTTP2.Error.target(.asterisk)) { try HTTP2.Request(message, scheme: .https) }
    }

    @Test
    func `a request with a field of one connection is not written`() throws {
        let request = HTTP2.Request(
            control: try HTTP2.Request(HTTP2.Field.Section(Self.head)).control,
            headers: [try HTTP.Field(name: "Connection", value: "close")]
        )
        #expect(throws: HTTP2.Error.connection(name: "connection")) { try HTTP2.Field.Section(request) }
    }
}

extension `IETF.RFC.9113.Request Tests` {
    @Test(arguments: ["", ":443", "example.org:65536"])
    func `an authority with an empty host or a port that Port cannot hold is refused`(authority: String) {
        let fields = [(":method", "GET"), (":scheme", "https"), (":authority", authority), (":path", "/")]
        #expect(fault(fields) == .invalid(.authority, value: authority))
    }

    @Test
    func `an authority or a Host that is none is refused`() {
        #expect(
            fault([(":method", "GET"), (":scheme", "https"), (":authority", "a b"), (":path", "/")])
                == .invalid(.authority, value: "a b")
        )
        #expect(fault(adding: [("host", "a b")]) == .host("a b"))
        #expect(
            fault([(":method", "GET\n"), (":scheme", "https"), (":path", "/")]) == .invalid(.method, value: "GET\n")
        )
    }

    @Test
    func `a request without an authority has a target without one`() throws {
        func target(_ fields: [(String, String)]) throws -> HTTP.Target {
            HTTP.Message.Request<Never>(try HTTP2.Request(HTTP2.Field.Section(fields))).target
        }
        let other = [(":method", "GET"), (":scheme", "example")]
        #expect(try target(other + [(":path", "/a")]) == .resource(.init(unchecked: "example:/a")))
        #expect(try target(other + [(":path", "//a")]) == .resource(.init(unchecked: "example:////a")))
        #expect(try target(other + [(":path", "/a"), ("host", "example.org")]) == .resource(.init(unchecked: "example:/a")))
        let https = [(":method", "GET"), (":scheme", "https"), (":path", "/a"), ("host", "a b")]
        #expect(try target(https) == .resource(.init(unchecked: "https:/a")))
    }

    @Test
    func `a Host in an asterisk request stays as it was`() throws {
        let section = HTTP2.Field.Section([
            (":method", "OPTIONS"), (":scheme", "https"), (":authority", "example.org"), (":path", "*"),
            ("host", "EXAMPLE.org"),
        ])
        let message = HTTP.Message.Request<Never>(try HTTP2.Request(section))
        #expect(message.headers[.host].map(\.text) == ["EXAMPLE.org"])
    }

    @Test
    func `a target whose method or protocol does not fit is refused`() throws {
        func fault(_ method: HTTP.Method, _ target: HTTP.Target, _ name: String? = nil) throws -> HTTP2.Error? {
            let message = HTTP.Message.Request<Never>(method: method, target: target)
            let name = try name.map { try HTTP.Token($0) }
            do throws(HTTP2.Error) {
                _ = try HTTP2.Request(message, scheme: .https, protocol: name)
                return nil
            } catch {
                return error
            }
        }
        let authority = HTTP.Target.authority(try .init("example.org:443"))
        let relative = HTTP.Target.resource(.init(unchecked: "//example.org/a"))
        let port = HTTP.Target.resource(.init(unchecked: "https://example.org:65536/a"))
        #expect(try fault(.get, authority) == .target(authority))
        #expect(try fault(.connect, authority, "websocket") == .target(authority))
        #expect(try fault(.connect, authority) == nil)
        #expect(try fault(.get, relative) == .target(relative))
        #expect(try fault(.get, port) == .invalid(.authority, value: "https://example.org:65536/a"))
        #expect(try fault(.get, .asterisk, "websocket") == .misplaced(.protocol))
    }

    @Test
    func `a URI without a host gives no authority, and one with userinfo keeps it`() throws {
        func request(_ target: String) throws -> HTTP2.Request {
            try HTTP2.Request(
                HTTP.Message.Request<Never>(method: .get, target: .resource(.init(unchecked: target))),
                scheme: .https
            )
        }
        #expect(try request("example:///a").control.authority == nil)
        #expect(try request("example:/a").control.authority == nil)
        #expect(try request("example://me@example.org/a").control.authority?.userinfo != nil)
        #expect(try request("https://example.org?q").control.path?.description == "/?q")
    }
}
