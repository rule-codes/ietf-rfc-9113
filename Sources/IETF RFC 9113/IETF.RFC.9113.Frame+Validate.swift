public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @inlinable
    func validate() throws(IETF.RFC.`9113`.Frame.Error) {
        if let part { return try part.validate() }
        switch self {
        case .priority, .reset:
            guard stream != .connection else { throw .connection(.protocol, .identifier) }

        case .data, .headers, .promise, .continuation, .unknown, .settings, .ping, .goaway, .window:
            break
        }
    }
}
