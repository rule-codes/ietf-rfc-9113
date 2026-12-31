public import Byte
public import IETF_RFC

extension IETF.RFC.`9113`.Frame {

    @frozen public struct Reader: Hashable {

        public let maximum: Size

        public init(maximum: Size = .initial) {
            self.maximum = maximum
        }
    }
}

extension IETF.RFC.`9113`.Frame.Reader {

    public func read(
        _ bytes: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Frame.Reading? {
        guard let header = IETF.RFC.`9113`.Frame.Header(bytes) else { return nil }
        if let refusal = try refusal(oversized: header) { return .refused(refusal, header) }
        let start = IETF.RFC.`9113`.Frame.Header.count
        let end = start + header.length.count
        guard bytes.count >= end else { return nil }
        do throws(IETF.RFC.`9113`.Frame.Error) {
            return .frame(try IETF.RFC.`9113`.Frame(header, payload: bytes.extracting(start..<end)), header)
        } catch {
            guard error.scope != .connection else { throw error }
            return .refused(error, header)
        }
    }
}

extension IETF.RFC.`9113`.Frame.Reader {

    func refusal(
        oversized header: IETF.RFC.`9113`.Frame.Header
    ) throws(IETF.RFC.`9113`.Frame.Error) -> IETF.RFC.`9113`.Frame.Error? {
        guard header.length > maximum else { return nil }
        guard !header.kind.isConnectionWide, header.stream != .connection else {
            throw .connection(.frameSize, .size)
        }
        return .stream(header.stream, .frameSize, .size)
    }
}
