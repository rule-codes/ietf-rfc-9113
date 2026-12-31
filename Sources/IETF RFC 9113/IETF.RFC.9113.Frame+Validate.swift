internal import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    func validate() throws(IETF.RFC.`9113`.Frame.Error) {
        if let part { return try part.validate() }
        switch self {
        case .priority, .reset:
            guard stream != .connection else { throw .connection(.protocol, .identifier) }

        case .settings(.values(let settings)):
            for setting in settings {
                try setting.validate()
            }

        case .data, .headers, .promise, .continuation, .unknown, .settings, .ping, .goaway, .window:
            break
        }
    }
}
