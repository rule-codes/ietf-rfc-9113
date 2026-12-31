internal import IETF_RFC

extension IETF.RFC.`9113`.Connection.Error {

    init(_ fault: IETF.RFC.`9113`.Frame.Error) {
        self =
            switch fault.cause {
            case .role: .role
            case .goaway: .closing
            case .state(let state): .state(state)
            case .concurrency: .concurrency
            case .push: .push
            case .window: .window
            default: .frame(fault)
            }
    }
}
