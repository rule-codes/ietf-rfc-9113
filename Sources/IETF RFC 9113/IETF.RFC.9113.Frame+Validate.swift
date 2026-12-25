internal import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    func validate() throws(IETF.RFC.`9113`.Frame.Error) {
        switch self {
        case .data, .headers, .priority, .reset, .continuation:
            guard stream != .connection else { throw .connection(.protocol, .identifier) }

        case .promise(let promise):
            guard stream != .connection else { throw .connection(.protocol, .identifier) }
            guard promise.promised.isServerInitiated else { throw .connection(.protocol, .promised) }

        case .settings(.values(let settings)):
            for setting in settings {
                try setting.validate()
            }

        case .unknown(let unknown):
            guard unknown.kind.name == nil else { throw .connection(.internal, .identifier) }

        case .settings, .ping, .goaway, .window:
            break
        }
    }
}
