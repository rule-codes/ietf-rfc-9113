internal import IETF_RFC

extension IETF.RFC.`9113`.Stream.ID {

    var isServerInitiated: Bool {
        self != .connection && rawValue.isMultiple(of: 2)
    }
}
