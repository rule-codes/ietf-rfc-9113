public import IETF_RFC

extension IETF.RFC.`9113`.Stream {

    @frozen public struct Priority: Hashable {

        public let dependency: ID

        public let weight: Weight

        public let exclusivity: Exclusivity

        public init(dependency: ID, weight: Weight, exclusivity: Exclusivity) {
            self.dependency = dependency
            self.weight = weight
            self.exclusivity = exclusivity
        }
    }
}
