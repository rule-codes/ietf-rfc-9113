public import IETF_RFC_3986
public import IETF_RFC_9110

extension IETF.RFC.`9113`.Request {

    @frozen public enum Control: Hashable {

        case resource(
            method: IETF.RFC.`9110`.Method,
            scheme: IETF.RFC.`3986`.URI.Scheme,
            authority: IETF.RFC.`3986`.URI.Authority?,
            path: Path
        )

        case connect(IETF.RFC.`3986`.URI.Authority)

        case extended(
            protocol: IETF.RFC.`9110`.Token,
            scheme: IETF.RFC.`3986`.URI.Scheme,
            authority: IETF.RFC.`3986`.URI.Authority?,
            path: Path
        )
    }
}

extension IETF.RFC.`9113`.Request.Control {

    public var method: IETF.RFC.`9110`.Method {
        switch self {
        case .resource(let method, _, _, _): method
        case .connect, .extended: .connect
        }
    }

    public var scheme: IETF.RFC.`3986`.URI.Scheme? {
        switch self {
        case .resource(_, let scheme, _, _), .extended(_, let scheme, _, _): scheme
        case .connect: nil
        }
    }

    public var authority: IETF.RFC.`3986`.URI.Authority? {
        switch self {
        case .resource(_, _, let authority, _), .extended(_, _, let authority, _): authority
        case .connect(let authority): authority
        }
    }

    public var path: IETF.RFC.`9113`.Request.Path? {
        switch self {
        case .resource(_, _, _, let path), .extended(_, _, _, let path): path
        case .connect: nil
        }
    }

    public var `protocol`: IETF.RFC.`9110`.Token? {
        switch self {
        case .extended(let name, _, _, _): name
        case .resource, .connect: nil
        }
    }

    var fields: [IETF.RFC.`9113`.Field] {
        [
            IETF.RFC.`9113`.Field(.method, method),
            `protocol`.map { IETF.RFC.`9113`.Field(.protocol, $0) },
            scheme.map { IETF.RFC.`9113`.Field(.scheme, $0) },
            authority.map { IETF.RFC.`9113`.Field(.authority, $0.text) },
            path.map { IETF.RFC.`9113`.Field(.path, $0) },
        ].compactMap(\.self)
    }
}

extension IETF.RFC.`9113`.Request.Control {

    init(_ checked: IETF.RFC.`9113`.Field.Section.Checked) throws(IETF.RFC.`9113`.Error) {
        let method = try Self.token(.method, checked.required(.method))
        let isConnect = method.description == "CONNECT"
        let name = checked.pseudo[.protocol]
        guard name == nil || isConnect else { throw .misplaced(.protocol) }

        if isConnect, name == nil {
            guard checked.pseudo[.scheme] == nil else { throw .misplaced(.scheme) }
            guard checked.pseudo[.path] == nil else { throw .misplaced(.path) }
            let text = try checked.required(.authority)
            let authority = try IETF.RFC.`3986`.URI.Authority(pseudo: text)
            guard authority.port != nil, authority.userinfo == nil else {
                throw .invalid(.authority, value: text)
            }
            self = .connect(authority)
            return
        }

        let scheme = try Self.scheme(checked.required(.scheme))
        let authority = try checked.pseudo[.authority].map { text throws(IETF.RFC.`9113`.Error) in
            let authority = try IETF.RFC.`3986`.URI.Authority(pseudo: text)
            guard authority.userinfo == nil || !scheme.isHTTP else { throw .invalid(.authority, value: text) }
            return authority
        }
        let text = try checked.required(.path)
        let path = try IETF.RFC.`9113`.Request.Path(text)
        guard path.isAllowed(for: method.description, over: scheme) else { throw .invalid(.path, value: text) }

        self =
            if let name {
                .extended(
                    protocol: try Self.token(.protocol, name),
                    scheme: scheme,
                    authority: authority,
                    path: path
                )
            } else {
                .resource(
                    method: IETF.RFC.`9110`.Method(rawValue: method.description),
                    scheme: scheme,
                    authority: authority,
                    path: path
                )
            }
    }

    init<Content>(
        _ message: IETF.RFC.`9110`.Message.Request<Content>,
        authority: IETF.RFC.`3986`.URI.Authority?,
        scheme: IETF.RFC.`3986`.URI.Scheme,
        protocol name: IETF.RFC.`9110`.Token?
    ) throws(IETF.RFC.`9113`.Error) {
        let path: IETF.RFC.`9113`.Request.Path
        var scheme = scheme
        switch message.target {
        case .authority(let authority):
            guard message.method == .connect, name == nil else { throw .target(message.target) }
            self = .connect(authority)
            return

        case .origin(let origin, let query):
            path = .origin(path: origin, query: query)

        case .resource(let resource):
            guard let named = resource.scheme else { throw .target(message.target) }
            scheme = named
            let text = resource.path?.description ?? ""
            path =
                if !text.isEmpty || !named.isHTTP {
                    try IETF.RFC.`9113`.Request.Path(text + (resource.query.map { "?\($0)" } ?? ""))
                } else if message.method == .options, resource.query == nil {
                    .asterisk
                } else {
                    .origin(path: [], query: resource.query)
                }

        case .asterisk:
            path = .asterisk
        }

        if let name {
            guard message.method == .connect else { throw .misplaced(.protocol) }
            self = .extended(protocol: name, scheme: scheme, authority: authority, path: path)
        } else {
            guard message.method != .connect else { throw .target(message.target) }
            self = .resource(method: message.method, scheme: scheme, authority: authority, path: path)
        }
    }

    private static func token(
        _ name: IETF.RFC.`9113`.Field.Pseudo,
        _ text: String
    ) throws(IETF.RFC.`9113`.Error) -> IETF.RFC.`9110`.Token {
        do throws(IETF.RFC.`9110`.Token.Error) {
            return try IETF.RFC.`9110`.Token(text)
        } catch {
            throw .invalid(name, value: text)
        }
    }

    private static func scheme(_ text: String) throws(IETF.RFC.`9113`.Error) -> IETF.RFC.`3986`.URI.Scheme {
        do throws(IETF.RFC.`3986`.URI.Scheme.Error) {
            return try IETF.RFC.`3986`.URI.Scheme(text)
        } catch {
            throw .invalid(.scheme, value: text)
        }
    }
}
