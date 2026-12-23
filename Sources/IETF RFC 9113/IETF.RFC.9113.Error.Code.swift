public import IETF_RFC

extension IETF.RFC.`9113`.Error {

    @frozen public struct Code: RawRepresentable, Hashable, Sendable {

        public let rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`9113`.Error.Code: CaseIterable {

    public static var none: Self { Self(rawValue: 0x00) }

    public static var `protocol`: Self { Self(rawValue: 0x01) }

    public static var `internal`: Self { Self(rawValue: 0x02) }

    public static var flowControl: Self { Self(rawValue: 0x03) }

    public static var settingsTimeout: Self { Self(rawValue: 0x04) }

    public static var streamClosed: Self { Self(rawValue: 0x05) }

    public static var frameSize: Self { Self(rawValue: 0x06) }

    public static var refusedStream: Self { Self(rawValue: 0x07) }

    public static var cancel: Self { Self(rawValue: 0x08) }

    public static var compression: Self { Self(rawValue: 0x09) }

    public static var connect: Self { Self(rawValue: 0x0A) }

    public static var enhanceYourCalm: Self { Self(rawValue: 0x0B) }

    public static var inadequateSecurity: Self { Self(rawValue: 0x0C) }

    public static var http11Required: Self { Self(rawValue: 0x0D) }

    public static var allCases: [Self] {
        [
            .none, .protocol, .internal, .flowControl, .settingsTimeout, .streamClosed, .frameSize,
            .refusedStream, .cancel, .compression, .connect, .enhanceYourCalm, .inadequateSecurity,
            .http11Required,
        ]
    }
}

extension IETF.RFC.`9113`.Error.Code {

    public var isDefined: Bool {
        name != nil
    }

    public var meaning: Self {
        isDefined ? self : .internal
    }

    public var name: String? {
        switch self {
        case .none: "NO_ERROR"
        case .protocol: "PROTOCOL_ERROR"
        case .internal: "INTERNAL_ERROR"
        case .flowControl: "FLOW_CONTROL_ERROR"
        case .settingsTimeout: "SETTINGS_TIMEOUT"
        case .streamClosed: "STREAM_CLOSED"
        case .frameSize: "FRAME_SIZE_ERROR"
        case .refusedStream: "REFUSED_STREAM"
        case .cancel: "CANCEL"
        case .compression: "COMPRESSION_ERROR"
        case .connect: "CONNECT_ERROR"
        case .enhanceYourCalm: "ENHANCE_YOUR_CALM"
        case .inadequateSecurity: "INADEQUATE_SECURITY"
        case .http11Required: "HTTP_1_1_REQUIRED"
        default: nil
        }
    }
}

extension IETF.RFC.`9113`.Error.Code: CustomStringConvertible {

    public var description: String {
        name ?? "0x" + String(rawValue, radix: 16)
    }
}
