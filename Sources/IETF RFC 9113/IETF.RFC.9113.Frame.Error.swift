public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Error: Swift::Error, Hashable {

        public let scope: Scope

        public let code: IETF.RFC.`9113`.Error.Code

        public let cause: Cause

        @inlinable
        public init(scope: Scope, code: IETF.RFC.`9113`.Error.Code, cause: Cause) {
            self.scope = scope
            self.code = code
            self.cause = cause
        }
    }
}

extension IETF.RFC.`9113`.Frame.Error {

    @inlinable
    static func connection(_ code: IETF.RFC.`9113`.Error.Code, _ cause: Cause) -> Self {
        Self(scope: .connection, code: code, cause: cause)
    }

    static func stream(_ id: IETF.RFC.`9113`.Stream.ID, _ code: IETF.RFC.`9113`.Error.Code, _ cause: Cause) -> Self {
        Self(scope: id == .connection ? .connection : .stream(id), code: code, cause: cause)
    }
}
