public import IETF_RFC_9110

extension IETF.RFC.`9113` {

    public enum Version {}
}

extension IETF.RFC.`9113`.Version {

    public static var value: IETF.RFC.`9110`.Version {
        do throws(IETF.RFC.`9110`.Version.Error) {
            return try IETF.RFC.`9110`.Version(major: 2, minor: 0)
        } catch {
            preconditionFailure()
        }
    }
}
