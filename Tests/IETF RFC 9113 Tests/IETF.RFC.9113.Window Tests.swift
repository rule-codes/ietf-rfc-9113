import Testing

@testable import IETF_RFC_9113

@Suite
struct `IETF.RFC.9113.Window Tests` {

    private static let numbers: [Int64] = {
        let largest = HTTP2.Window.largest
        let spread = (1...40).map { ($0 * 48_271 * 65_537 * 9_973) % largest }
        return [0, 1, 2, largest - 1, largest] + spread
    }()

    @Test
    func `a window gives what it holds and grows to the largest, whatever it was`() {
        for size in Self.numbers {
            for available in Self.numbers + Self.numbers.map({ -$0 }) {
                let window = HTTP2.Window(available: available)
                let less = size <= available || size == 0 ? available - size : nil
                let more = available + size <= HTTP2.Window.largest ? available + size : nil
                #expect(window.taking(Int(size))?.available == less)
                #expect(window.adding(size)?.available == more)
                #expect(window.adding(-size)?.available == available - size)
            }
        }
    }

    @Test
    func `the next stream of a side is two further, up to the largest`() {
        for number in Self.numbers.map(UInt32.init) {
            let next = HTTP2.Stream.ID(discardingReserved: number).next
            #expect(next == HTTP2.Stream.ID(rawValue: number + 2))
        }
    }
}
