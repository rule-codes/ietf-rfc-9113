internal import Byte
internal import IETF_RFC

extension IETF.RFC.`9113`.Frame.Header {

    func serialize<Output: RangeReplaceableCollection<Byte>>(into output: inout Output) {
        length.serialize(length: &output)
        kind.serialize(into: &output)
        flags.serialize(into: &output)
        stream.serialize(into: &output)
    }
}
