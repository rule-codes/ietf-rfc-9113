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
        guard count > 0 else { return self }
        return Int64(count) <= available ? Self(available: available - Int64(count)) : nil
    }

    func adding(_ count: Int64) -> Self? {
        let (sum, isOver) = available.addingReportingOverflow(count)
        return isOver || sum > Self.largest ? nil : Self(available: sum)
    }
}
