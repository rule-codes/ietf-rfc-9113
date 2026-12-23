public import IETF_RFC_3986
import IETF_RFC_9110

extension IETF.RFC.`9113`.Request {

    @frozen public enum Path: Hashable {

        case origin(path: IETF.RFC.`3986`.URI.Path, query: IETF.RFC.`3986`.URI.Query?)

        case asterisk
    }
}

extension IETF.RFC.`9113`.Request.Path {

    public init(_ text: String) throws(IETF.RFC.`9113`.Error) {
        guard text.utf8.allSatisfy({ (0x21...0x7E).contains($0) && $0 != UInt8(ascii: "#") }) else {
            throw .invalid(.path, value: text)
        }
        guard !text.isEmpty else {
            do throws(IETF.RFC.`3986`.URI.Path.Error) {
                self = .origin(path: try IETF.RFC.`3986`.URI.Path(text), query: nil)
                return
            } catch {
                throw .invalid(.path, value: text)
            }
        }
        let target: IETF.RFC.`9110`.Target
        do throws(IETF.RFC.`9110`.Target.Error) {
            target = try IETF.RFC.`9110`.Target(text)
        } catch {
            throw .invalid(.path, value: text)
        }
        switch target {
        case .origin(let path, let query): self = .origin(path: path, query: query)
        case .asterisk: self = .asterisk
        case .resource, .authority: throw .invalid(.path, value: text)
        }
    }

    func isAllowed(for method: String, over scheme: IETF.RFC.`3986`.URI.Scheme) -> Bool {
        switch self {
        case .asterisk: method == "OPTIONS"
        case .origin(let path, _): path.isAbsolute || (path.isEmpty && !scheme.isHTTP)
        }
    }
}

extension IETF.RFC.`9113`.Request.Path: CustomStringConvertible {

    public var description: String {
        switch self {
        case .asterisk: "*"
        case .origin(let path, let query): query.map { "\(path)?\($0)" } ?? path.description
        }
    }
}
