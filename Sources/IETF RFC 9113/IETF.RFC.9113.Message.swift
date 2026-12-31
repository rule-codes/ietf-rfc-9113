public import Cardinal
public import IETF_RFC_9110

extension IETF.RFC.`9113` {

    public struct Message: Hashable {

        public let kind: Kind

        public private(set) var stage: Stage

        private var remaining: UInt?

        private var isEmpty: Bool

        public init(_ kind: Kind) {
            self.kind = kind
            self.stage = .head
            self.remaining = nil
            self.isEmpty = false
        }
    }
}

extension IETF.RFC.`9113`.Message {

    public mutating func head(
        _ status: IETF.RFC.`9110`.Status? = nil,
        length: IETF.RFC.`9110`.Content.Length? = nil,
        end: IETF.RFC.`9113`.Stream.End = .open
    ) throws(Error) {
        guard stage == .head else { throw .late }
        let isTunnel: Bool
        switch (kind, status) {
        case (.request(let method), nil):
            isTunnel = method == .connect

        case (.response(let method), let status?):
            guard !status.isInformational else {
                guard end == .open, status != .switchingProtocols else { throw .informational(status) }
                return
            }
            isTunnel = method == .connect && status.isSuccessful
            isEmpty = method == .head || status == .noContent || status == .notModified

        case (.request, _?), (.response, nil):
            throw .status
        }
        stage = isTunnel ? .tunnel : .content
        remaining = isTunnel || isEmpty ? nil : length.map { UInt($0.count) }
        try finish(end)
    }

    public mutating func data(_ count: Cardinal, end: IETF.RFC.`9113`.Stream.End = .open) throws(Error) {
        switch stage {
        case .head: throw .early
        case .ended: throw .late
        case .content, .tunnel: break
        }
        guard !isEmpty || count == .zero else { throw .content }
        if let remaining {
            let count = UInt(count)
            guard count <= remaining else { throw .length }
            self.remaining = remaining - count
        }
        try finish(end)
    }

    public mutating func trailers(end: IETF.RFC.`9113`.Stream.End) throws(Error) {
        switch stage {
        case .head: throw .early
        case .ended: throw .late
        case .tunnel: throw .trailers
        case .content: break
        }
        guard end == .ended else { throw .trailers }
        try finish(end)
    }

    private mutating func finish(_ end: IETF.RFC.`9113`.Stream.End) throws(Error) {
        guard end == .ended else { return }
        guard remaining ?? 0 == 0 else { throw .length }
        stage = .ended
    }
}
