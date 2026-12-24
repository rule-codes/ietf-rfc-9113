import Byte
import IETF_RFC_3986
import IETF_RFC_9110

extension IETF.RFC.`3986`.URI.Authority {

    init(pseudo text: String) throws(IETF.RFC.`9113`.Error) {
        do throws(Error) {
            try self.init(text)
        } catch {
            throw .invalid(.authority, value: text)
        }
        guard host != .registeredName(""), unheldPort == nil else { throw .invalid(.authority, value: text) }
    }

    init(host value: IETF.RFC.`9110`.Field.Value) throws(IETF.RFC.`9113`.Error) {
        do throws(IETF.RFC.`9110`.Host.Error) {
            self = try IETF.RFC.`9110`.Host(value.text).authority
        } catch {
            throw .host(value.text)
        }
    }

    var text: String {
        var bytes: [Byte] = []
        Self.serialize(self, into: &bytes)
        return String(decoding: bytes, as: UTF8.self)
    }

    func isSame(
        as host: IETF.RFC.`9110`.Field.Value,
        over scheme: IETF.RFC.`3986`.URI.Scheme?
    ) -> Bool {
        do throws(IETF.RFC.`9113`.Error) {
            let named = try Self(host: host)
            return named.host == self.host
                && (named.port ?? scheme?.defaultPort) == (port ?? scheme?.defaultPort)
        } catch {
            return false
        }
    }
}
