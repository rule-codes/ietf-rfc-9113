public import IETF_RFC

extension IETF.RFC.`9113`.Frame.Reader.Cursor {

    @frozen public enum Opening: Hashable {

        case preface

        case frame
    }
}
