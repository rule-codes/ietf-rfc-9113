#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_9110
    import IETF_RFC_9113
    import Testing

    extension Allocations {

        private static let ping = [Byte](bitPatterns: [0, 0, 8, 6, 1, 0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8] as [UInt8])

        private static let settings = [Byte](bitPatterns: [0, 0, 0, 4, 0, 0, 0, 0, 0] as [UInt8])

        private static let data = [Byte](bitPatterns: [0, 0, 3, 0, 8, 0, 0, 0, 1, 1, 7, 0] as [UInt8])

        @Test
        func `a frame header is read without an allocation`() {
            let bytes = Self.ping
            Self.record("IETF.RFC.`9113`.Frame.Header.init(_:)", expected: 0) {
                Benchmark.consume(IETF.RFC.`9113`.Frame.Header(bytes.span))
            }
        }

        @Test
        func `a ping is read without an allocation`() {
            let bytes = Self.ping
            let reader = IETF.RFC.`9113`.Frame.Reader()
            Self.record("IETF.RFC.`9113`.Frame.Reader.read(_:)", expected: 0) {
                do {
                    Benchmark.consume(try reader.read(bytes.span))
                } catch {
                    Benchmark.consume(0)
                }
            }
        }

        @Test
        func `the window frame holds no buffer`() throws {
            let increment = try #require(IETF.RFC.`9113`.Frame.Window.Increment(rawValue: 1))
            Self.record("IETF.RFC.`9113`.Frame.Window.init(stream:increment:)", expected: 0) {
                Benchmark.consume(IETF.RFC.`9113`.Frame.Window(stream: .connection, increment: increment))
            }
        }

        @Test
        func `an acknowledged ping reaches the caller without an allocation`() throws {
            var client = try IETF.RFC.`9113`.Connection(role: .client)
            _ = try client.receive(Self.settings.span, at: .zero)
            let bytes = Self.ping
            Self.record("IETF.RFC.`9113`.Connection.receive(_:at:)", expected: 0) {
                do {
                    Benchmark.consume(try client.receive(bytes.span, at: .zero))
                } catch {
                    Benchmark.consume(0)
                }
            }
        }

        @Test
        func `credit writes one frame`() throws {
            var client = try IETF.RFC.`9113`.Connection(role: .client)
            let increment = try #require(IETF.RFC.`9113`.Frame.Window.Increment(rawValue: 1))
            Self.record("IETF.RFC.`9113`.Connection.credit(_:on:)", expected: 7) {
                do {
                    Benchmark.consume(try client.credit(increment, on: .connection))
                } catch {
                    Benchmark.consume(0)
                }
            }
        }
    }
#endif
