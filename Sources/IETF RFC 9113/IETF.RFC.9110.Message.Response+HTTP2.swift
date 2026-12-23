public import IETF_RFC_9110

extension IETF.RFC.`9110`.Message.Response {

    public init(
        _ section: IETF.RFC.`9113`.Field.Section,
        content: Content? = nil,
        trailers: IETF.RFC.`9110`.Message.Trailers = []
    ) throws(IETF.RFC.`9113`.Error) {
        let checked = try IETF.RFC.`9113`.Field.Section.Checked(section, allowing: [.status])
        self.init(
            status: try IETF.RFC.`9110`.Status(checked),
            headers: IETF.RFC.`9110`.Message.Headers(checked.fields),
            content: content,
            trailers: trailers
        )
    }
}
