public import IETF_RFC_9110

extension IETF.RFC.`9113`.Message {

    @frozen public enum Kind: Hashable {

        case request(IETF.RFC.`9110`.Method)

        case response(to: IETF.RFC.`9110`.Method)
    }
}
