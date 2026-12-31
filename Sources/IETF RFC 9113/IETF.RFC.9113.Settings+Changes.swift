public import IETF_RFC

extension IETF.RFC.`9113`.Settings {

    public func changes(since old: Self) -> [IETF.RFC.`9113`.Setting] {
        var changes: [IETF.RFC.`9113`.Setting] = []
        if headerTableSize != old.headerTableSize {
            changes.append(.init(identifier: .headerTableSize, value: headerTableSize))
        }
        if push != old.push {
            changes.append(.init(identifier: .enablePush, value: push == .enabled ? 1 : 0))
        }
        if let maximumConcurrentStreams, maximumConcurrentStreams != old.maximumConcurrentStreams {
            changes.append(.init(identifier: .maximumConcurrentStreams, value: maximumConcurrentStreams))
        }
        if initialWindowSize != old.initialWindowSize {
            changes.append(.init(identifier: .initialWindowSize, value: initialWindowSize))
        }
        if maximumFrameSize != old.maximumFrameSize {
            changes.append(.init(identifier: .maximumFrameSize, value: UInt32(maximumFrameSize.count)))
        }
        if let maximumHeaderListSize, maximumHeaderListSize != old.maximumHeaderListSize {
            changes.append(.init(identifier: .maximumHeaderListSize, value: maximumHeaderListSize))
        }
        if extendedConnect != old.extendedConnect {
            changes.append(.init(identifier: .enableConnectProtocol, value: extendedConnect == .enabled ? 1 : 0))
        }
        return changes
    }
}
