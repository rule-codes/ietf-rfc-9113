import IETF_RFC_9113

extension HTTP2.Connection.State {

    static func connected(
        _ role: HTTP2.Connection.Role,
        remembered: UInt16 = 256,
        local: [HTTP2.Setting] = [],
        remote: [HTTP2.Setting] = []
    ) throws -> Self {
        var state = Self(role: role, remembered: remembered)
        if role == .client { _ = try state.send(.preface) }
        _ = try state.send(.settings(local))
        if role == .server { _ = try state.receive(.preface) }
        _ = try state.receive(.settings(remote))
        _ = try state.send(.acknowledgement)
        _ = try state.receive(.acknowledgement)
        return state
    }
}
