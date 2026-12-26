public import Byte
public import IETF_RFC
internal import Product_Macro

extension IETF.RFC.`9113`.Frame {

    @Memberwise
    @frozen public struct Headers: Hashable, Sendable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let fragment: [Byte]

        @Default(IETF.RFC.`9113`.Stream.End.open)
        public let end: IETF.RFC.`9113`.Stream.End

        @Default(IETF.RFC.`9113`.Field.Block.Completion.completed)
        public let completion: IETF.RFC.`9113`.Field.Block.Completion

        @Default(nil)
        public let priority: IETF.RFC.`9113`.Stream.Priority?

        @Default(nil)
        public let padding: Padding?
    }
}
