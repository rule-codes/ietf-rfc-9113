public import IETF_RFC

extension IETF.RFC.`9113`.Field.Block {

    @frozen public enum Completion: Hashable, Sendable {

        case continued

        case completed
    }
}
