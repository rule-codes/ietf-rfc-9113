public import IETF_RFC

extension IETF.RFC.`9113` {

    @frozen public struct Window: Hashable, Sendable {

        public let available: Int64
    }
}

extension IETF.RFC.`9113`.Window {

    static var largest: Int64 { 0x7FFF_FFFF }

    static var initial: Self { Self(available: 65_535) }

    func taking(_ count: Int) -> Self? {
        Int64(count) <= available || count == 0 ? Self(available: available - Int64(count)) : nil
    }

    func adding(_ count: Int64) -> Self? {
        available + count <= Self.largest ? Self(available: available + count) : nil
    }
}
