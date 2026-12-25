internal import IETF_RFC

extension IETF.RFC.`9113`.Connection {

    enum Stage {

        case preface

        case settings

        case running

        case ended(IETF.RFC.`9113`.Frame.Error)
    }
}
