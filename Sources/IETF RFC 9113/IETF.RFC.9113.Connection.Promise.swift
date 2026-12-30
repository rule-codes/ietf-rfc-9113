public import IETF_RFC
public import IETF_RFC_7541

extension IETF.RFC.`9113`.Connection {

    @frozen public struct Promise: Hashable {

        public let stream: IETF.RFC.`9113`.Stream.ID

        public let promised: IETF.RFC.`9113`.Stream.ID

        public let fields: [IETF.RFC.`7541`.Field]
    }
}
