public import IETF_RFC

extension IETF.RFC.`9113` {

    @frozen public struct Setting: Hashable {

        public let identifier: Identifier

        public let value: UInt32

        public init(identifier: Identifier, value: UInt32) {
            self.identifier = identifier
            self.value = value
        }
    }
}

extension IETF.RFC.`9113`.Setting {

    @inlinable
    public func validate() throws(IETF.RFC.`9113`.Frame.Error) {
        switch identifier {
        case .enablePush where value > 1, .enableConnectProtocol where value > 1:
            throw .connection(.protocol, .setting(self))

        case .initialWindowSize where value > 0x7FFF_FFFF:
            throw .connection(.flowControl, .setting(self))

        case .maximumFrameSize where !(16_384...0x00FF_FFFF).contains(value):
            throw .connection(.protocol, .setting(self))

        default:
            break
        }
    }
}
