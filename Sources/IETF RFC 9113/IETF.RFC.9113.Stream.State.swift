public import IETF_RFC

extension IETF.RFC.`9113`.Stream {

    @frozen public enum State: Hashable, Sendable {

        case idle

        case reservedLocal

        case reservedRemote

        case open

        case halfClosedLocal

        case halfClosedRemote

        case closed
    }
}

extension IETF.RFC.`9113`.Stream.State {

    public var isActive: Bool {
        switch self {
        case .open, .halfClosedLocal, .halfClosedRemote: true
        case .idle, .reservedLocal, .reservedRemote, .closed: false
        }
    }

    var mirrored: Self {
        switch self {
        case .reservedLocal: .reservedRemote
        case .reservedRemote: .reservedLocal
        case .halfClosedLocal: .halfClosedRemote
        case .halfClosedRemote: .halfClosedLocal
        case .idle, .open, .closed: self
        }
    }

    public func sending(_ action: IETF.RFC.`9113`.Stream.Action) -> Self? {
        switch (self, action) {
        case (.idle, .headers(.open)), (.open, .headers(.open)), (.open, .data(.open)): .open
        case (.idle, .headers(.ended)), (.open, .headers(.ended)), (.open, .data(.ended)): .halfClosedLocal
        case (.reservedLocal, .headers(.open)): .halfClosedRemote
        case (.halfClosedRemote, .headers(.open)), (.halfClosedRemote, .data(.open)): .halfClosedRemote
        case (.reservedLocal, .headers(.ended)): .closed
        case (.halfClosedRemote, .headers(.ended)), (.halfClosedRemote, .data(.ended)): .closed
        case (.idle, .promise): .reservedLocal
        case (.idle, .reset), (.closed, .reset): nil
        case (_, .reset): .closed
        case (.reservedRemote, .window), (.open, .window): self
        case (.halfClosedLocal, .window), (.halfClosedRemote, .window): self
        default: nil
        }
    }

    public func receiving(_ action: IETF.RFC.`9113`.Stream.Action) -> Self? {
        mirrored.sending(action)?.mirrored
    }
}
