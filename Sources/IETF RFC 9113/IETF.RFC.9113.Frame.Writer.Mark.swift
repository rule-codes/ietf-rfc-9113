public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Writer {

    @frozen public struct Mark: Hashable {

        let position: Int

        let padding: IETF.RFC.`9113`.Frame.Padding?
    }
}
