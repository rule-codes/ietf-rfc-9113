internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    enum Opening {

        case preface

        case settings

        case done
    }
}

extension IETF.RFC.`9113`.Connection.Opening {

    mutating func pass(_ signal: IETF.RFC.`9113`.Connection.Signal) throws(IETF.RFC.`9113`.Frame.Error) {
        switch (self, signal) {
        case (.preface, .preface): self = .settings
        case (.settings, .settings): self = .done
        case (.done, .preface), (.preface, _), (.settings, _): throw .connection(.protocol, .preface)
        case (.done, _): break
        }
    }
}
