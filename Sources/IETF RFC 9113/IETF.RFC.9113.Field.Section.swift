public import IETF_RFC_9110

extension IETF.RFC.`9113`.Field {

    @frozen public struct Section: Hashable, Sendable {

        public let fields: [IETF.RFC.`9113`.Field]

        public init(_ fields: [IETF.RFC.`9113`.Field]) {
            self.fields = fields
        }
    }
}

extension IETF.RFC.`9113`.Field.Section {

    public init(_ request: IETF.RFC.`9113`.Request) throws(IETF.RFC.`9113`.Error) {
        let pseudo = request.control.fields
        let checked = try Checked(Self(pseudo: pseudo, request.headers), allowing: IETF.RFC.`9113`.Request.pseudo)
        _ = try IETF.RFC.`9113`.Request(checked)
        self.init(pseudo: pseudo, checked.fields)
    }

    public init<Content>(
        _ response: IETF.RFC.`9110`.Message.Response<Content>
    ) throws(IETF.RFC.`9113`.Error) {
        let pseudo = [IETF.RFC.`9113`.Field(.status, response.status)]
        let checked = try Checked(Self(pseudo: pseudo, response.headers), allowing: [.status])
        _ = try IETF.RFC.`9110`.Status(checked)
        self.init(pseudo: pseudo, checked.fields)
    }

    public init(_ trailers: IETF.RFC.`9110`.Message.Trailers) throws(IETF.RFC.`9113`.Error) {
        self.init(pseudo: [], try Checked(Self(pseudo: [], trailers), allowing: []).fields)
    }

    private init(pseudo: [IETF.RFC.`9113`.Field], _ fields: some Swift.Collection<IETF.RFC.`9110`.Field>) {
        self.init(
            pseudo
                + fields.map { field in
                    IETF.RFC.`9113`.Field(name: field.name.description.lowercased(), value: field.value.text)
                }
        )
    }
}
