public import IETF_RFC_9110

extension IETF.RFC.`9110`.Message.Trailers {

    public init(_ section: IETF.RFC.`9113`.Field.Section) throws(IETF.RFC.`9113`.Error) {
        self.init(try IETF.RFC.`9113`.Field.Section.Checked(section, as: .trailers).fields)
    }
}
