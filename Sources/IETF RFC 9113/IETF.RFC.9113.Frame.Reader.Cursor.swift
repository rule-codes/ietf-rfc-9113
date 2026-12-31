public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Reader {

    public struct Cursor: Hashable {

        public let reader: IETF.RFC.`9113`.Frame.Reader

        var stage: Stage

        public init(
            reader: IETF.RFC.`9113`.Frame.Reader = IETF.RFC.`9113`.Frame.Reader(),
            expecting opening: Opening = .frame
        ) {
            self.reader = reader
            self.stage =
                switch opening {
                case .preface: .preface(matched: 0)
                case .frame: .header
                }
        }
    }
}
