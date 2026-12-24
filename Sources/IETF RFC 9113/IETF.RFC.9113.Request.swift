public import IETF_RFC_3986
public import IETF_RFC_9110

extension IETF.RFC.`9113` {

    @frozen public struct Request: Hashable {

        public var control: Control

        public var headers: IETF.RFC.`9110`.Message.Headers

        public init(control: Control, headers: IETF.RFC.`9110`.Message.Headers = []) {
            self.control = control
            self.headers = headers
        }
    }
}

extension IETF.RFC.`9113`.Request {

    static var pseudo: Set<IETF.RFC.`9113`.Field.Pseudo> {
        [.method, .scheme, .authority, .path, .protocol]
    }

    public init(_ section: IETF.RFC.`9113`.Field.Section) throws(IETF.RFC.`9113`.Error) {
        try self.init(IETF.RFC.`9113`.Field.Section.Checked(section, allowing: Self.pseudo))
    }

    init(_ checked: IETF.RFC.`9113`.Field.Section.Checked) throws(IETF.RFC.`9113`.Error) {
        self.init(
            control: try Control(checked),
            headers: IETF.RFC.`9110`.Message.Headers(checked.fields)
        )
        guard let authority = control.authority else { return }
        for host in headers[.host] {
            guard authority.isSame(as: host, over: control.scheme) else { throw .host(host.text) }
        }
    }
}

extension IETF.RFC.`9113`.Request {

    public init<Content>(
        _ message: IETF.RFC.`9110`.Message.Request<Content>,
        scheme: IETF.RFC.`3986`.URI.Scheme,
        protocol: IETF.RFC.`9110`.Token? = nil
    ) throws(IETF.RFC.`9113`.Error) {
        var headers = message.headers
        let authority: IETF.RFC.`3986`.URI.Authority?
        switch message.target {
        case .resource(let resource):
            guard resource.unheldPort == nil else { throw .invalid(.authority, value: resource.value) }
            authority = resource.host.flatMap { host in
                host == .registeredName("")
                    ? nil : IETF.RFC.`3986`.URI.Authority(userinfo: resource.userinfo, host: host, port: resource.port)
            }

        case .authority(let named):
            authority = named

        case .origin, .asterisk:
            authority = try headers[.host].first.map { host throws(IETF.RFC.`9113`.Error) in
                try IETF.RFC.`3986`.URI.Authority(host: host)
            }
            headers.remove(.host)
        }
        self.init(
            control: try Control(message, authority: authority, scheme: scheme, protocol: `protocol`),
            headers: headers
        )
    }
}
