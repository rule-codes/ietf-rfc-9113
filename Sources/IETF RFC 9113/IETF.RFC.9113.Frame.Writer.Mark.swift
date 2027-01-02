public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Writer {

    @frozen public struct Mark: Hashable {

        @usableFromInline
        let position: Int

        @usableFromInline
        let padding: IETF.RFC.`9113`.Frame.Padding?

        @inlinable
        init(position: Int, padding: IETF.RFC.`9113`.Frame.Padding?) {
            self.position = position
            self.padding = padding
        }
    }
}
