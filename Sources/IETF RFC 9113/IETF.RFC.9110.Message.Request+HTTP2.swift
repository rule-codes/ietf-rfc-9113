import IETF_RFC_3986
public import IETF_RFC_9110

extension IETF.RFC.`9110`.Message.Request {

    public init(
        _ request: IETF.RFC.`9113`.Request,
        content: Content? = nil,
        trailers: IETF.RFC.`9110`.Message.Trailers = []
    ) {
        var headers = request.headers
        let target: IETF.RFC.`9110`.Target
        switch request.control {
        case .connect(let authority):
            target = .authority(authority)

        case .resource(_, _, let authority, .asterisk), .extended(_, _, let authority, .asterisk):
            target = .asterisk
            if let authority, headers[.host].isEmpty {
                let host = IETF.RFC.`9110`.Field.Value(unchecked: authority.text)
                headers = IETF.RFC.`9110`.Message.Headers([.init(name: .host, value: host)] + headers)
            }

        case .resource(_, let scheme, let authority, let path), .extended(_, let scheme, let authority, let path):
            let named =
                (authority ?? (scheme.isHTTP ? Self.host(in: headers) : nil)).map { "//" + $0.text }
                ?? (path.description.hasPrefix("//") ? "//" : "")
            target = .resource(IETF.RFC.`3986`.URI(unchecked: "\(scheme):\(named)\(path)"))
        }
        self.init(
            method: request.control.method,
            target: target,
            headers: headers,
            content: content,
            trailers: trailers
        )
    }

    private static func host(in headers: IETF.RFC.`9110`.Message.Headers) -> IETF.RFC.`3986`.URI.Authority? {
        guard let value = headers[.host].first else { return nil }
        do throws(IETF.RFC.`9113`.Error) {
            return try IETF.RFC.`3986`.URI.Authority(host: value)
        } catch {
            return nil
        }
    }
}
